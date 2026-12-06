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

@DriftDatabase(tables: [Settings, Profiles, Drafts])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(drafts);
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
