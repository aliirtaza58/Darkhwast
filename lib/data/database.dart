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

@DriftDatabase(tables: [Settings, Profiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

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
