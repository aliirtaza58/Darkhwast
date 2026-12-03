import 'dart:io';

import 'package:darkhwast/data/database.dart';
import 'package:flutter_test/flutter_test.dart';

const imran = Profile(
  id: 1,
  nameUr: 'عمران احمد',
  nameRoman: 'Imran Ahmed',
  cnic: '35202-1234567-1',
  phone: '0300-1234567',
  city: 'lahore',
);

void main() {
  late Directory folder;
  late File file;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('darkhwast');
    file = File('${folder.path}/test.db');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('data is saved and the file is really encrypted', () async {
    var database = AppDatabase(openEncrypted(file, 'right key'));
    await database.saveProfile(imran);
    await database.saveSetting('language', 'en');
    await database.close();

    final bytes = String.fromCharCodes(file.readAsBytesSync());
    expect(bytes, isNot(contains('SQLite format 3')));
    expect(bytes, isNot(contains('35202-1234567-1')));
    expect(bytes, isNot(contains('Imran')));

    database = AppDatabase(openEncrypted(file, 'right key'));
    expect(await database.profile(), imran);
    expect(await database.setting('language'), 'en');
    await database.close();
  });

  test('the wrong key cannot open it', () async {
    final database = AppDatabase(openEncrypted(file, 'right key'));
    await database.saveProfile(imran);
    await database.close();

    final wrong = AppDatabase(openEncrypted(file, 'wrong key'));
    await expectLater(wrong.profile(), throwsA(anything));
    await wrong.close();
  });

  test('saving again replaces the profile', () async {
    final database = AppDatabase(openEncrypted(file, 'key'));
    await database.saveProfile(imran);
    await database.saveProfile(imran.copyWith(city: 'kasur'));
    expect((await database.profile())!.city, 'kasur');
    await database.close();
  });
}
