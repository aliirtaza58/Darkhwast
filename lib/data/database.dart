import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// There is only one profile, always saved with id 1.
@DataClassName('Profile')
class Profiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get nameUr => text()();
  TextColumn get nameRoman => text()();
  TextColumn get cnic => text()();
  TextColumn get phone => text()();
  TextColumn get city => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// One unfinished application per workflow. Lists and maps are saved as JSON.
@DataClassName('DraftRow')
class Drafts extends Table {
  TextColumn get workflowId => text()();
  TextColumn get answers => text()();
  TextColumn get pending => text()();
  TextColumn get ticks => text()();
  IntColumn get step => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {workflowId};
}

// A finished application. The letter is kept so its PDF can be made again.
// status is ready, submitted or solved.
@DataClassName('Complaint')
class Complaints extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get workflowId => text()();
  TextColumn get month => text()();
  TextColumn get refNo => text()();
  TextColumn get letter => text()();
  TextColumn get receipt => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get submittedAt => dateTime().nullable()();
  DateTimeColumn get remindAt => dateTime().nullable()();
}

@DriftDatabase(tables: [Settings, Profiles, Drafts, Complaints])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(drafts);
      if (from < 3) await m.createTable(complaints);
    },
  );

  Future<String?> setting(String key) async {
    final query = select(settings)..where((row) => row.key.equals(key));
    return (await query.getSingleOrNull())?.value;
  }

  Future<void> saveSetting(String key, String value) {
    return into(
      settings,
    ).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
  }

  Future<Profile?> profile() => select(profiles).getSingleOrNull();

  Future<void> saveProfile(Profile profile) {
    return into(profiles).insertOnConflictUpdate(profile);
  }

  Future<DraftRow?> draft(String workflowId) {
    final query = select(drafts)
      ..where((row) => row.workflowId.equals(workflowId));
    return query.getSingleOrNull();
  }

  Future<void> saveDraft(DraftRow draft) {
    return into(drafts).insertOnConflictUpdate(draft);
  }

  Future<void> deleteDraft(String workflowId) {
    return (delete(
      drafts,
    )..where((row) => row.workflowId.equals(workflowId))).go();
  }

  // Empties every table for "Delete all my data".
  Future<void> deleteEverything() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  }).then((_) => customStatement('VACUUM'));

  Future<int> addComplaint(ComplaintsCompanion complaint) {
    return into(complaints).insert(complaint);
  }

  Future<void> updateComplaint(Complaint complaint) {
    return update(complaints).replace(complaint);
  }
}

QueryExecutor openEncrypted(File file, String key) {
  return NativeDatabase.createInBackground(
    file,
    setup: (db) {
      // never write personal data with a SQLite build that cannot encrypt
      if (db.select('PRAGMA cipher').isEmpty) {
        throw StateError('SQLite was built without encryption');
      }
      db.execute("PRAGMA key = '$key'");
    },
  );
}

// Deletes the app's cache folder, where shared PDFs are left.
// Tests replace this, as there is no phone folder there.
final clearCacheProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    final cache = await getTemporaryDirectory();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  },
);

Future<AppDatabase> openAppDatabase() async {
  const storage = FlutterSecureStorage();
  final folder = await getApplicationSupportDirectory();
  final file = File('${folder.path}/darkhwast.db');
  var key = await storage.read(key: 'db_key');
  if (key == null) {
    // a database without its key can never be read again
    if (file.existsSync()) file.deleteSync();
    final random = Random.secure();
    key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await storage.write(key: 'db_key', value: key);
  }
  return AppDatabase(openEncrypted(file, key));
}

final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('set in main.dart'),
);

// Refresh with ref.invalidate(profileProvider) after saving the profile.
final profileProvider = FutureProvider<Profile?>(
  (ref) => ref.watch(databaseProvider).profile(),
);

// Newest first. Refresh with ref.invalidate(complaintsProvider) after a change.
final complaintsProvider = FutureProvider<List<Complaint>>((ref) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.complaints)
    ..orderBy([(row) => OrderingTerm.desc(row.createdAt)]);
  return query.get();
});

final complaintProvider = FutureProvider.family<Complaint?, int>((ref, id) {
  // follows the list, so refreshing the list refreshes this too
  ref.watch(complaintsProvider);
  final db = ref.watch(databaseProvider);
  final query = db.select(db.complaints)..where((row) => row.id.equals(id));
  return query.getSingleOrNull();
});

// Small saved choices from the settings screen, such as the text size.
class SettingNotifier extends AsyncNotifier<String?> {
  SettingNotifier(this.key);

  final String key;

  @override
  Future<String?> build() => ref.watch(databaseProvider).setting(key);

  Future<void> set(String value) async {
    state = AsyncData(value);
    await ref.read(databaseProvider).saveSetting(key, value);
  }
}

final settingProvider =
    AsyncNotifierProvider.family<SettingNotifier, String?, String>(
      SettingNotifier.new,
    );
