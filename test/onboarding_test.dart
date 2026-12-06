import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/language.dart';
import 'package:darkhwast/router.dart';
import 'package:darkhwast/services/auth_service.dart';
import 'package:darkhwast/widgets/darkhwast_button.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  late AppDatabase database;
  setUp(() => database = AppDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  Finder field(int index) => find.byType(TextField).at(index);

  testWidgets('a new user goes from language to home', (tester) async {
    final auth = FakeAuth();
    await openApp(tester, database: database, auth: auth);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(await database.setting('language'), 'en');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(field(0), '300 0000001');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(auth.phone, '0300-0000001');

    await tester.enterText(field(0), '111111');
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The code is not right'), findsOneWidget);

    await tester.enterText(field(0), '123456');
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('Your details'), findsOneWidget);

    await tester.enterText(field(0), 'Imran Ahmed');
    await tester.enterText(field(2), '3520212345671');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('What do you want to do?'), findsOneWidget);
    final profile = await database.profile();
    expect(profile!.cnic, '35202-1234567-1');
    expect(profile.phone, '0300-0000001');
  });

  testWidgets('a wrong mobile number is not sent', (tester) async {
    final auth = FakeAuth();
    await openApp(tester, path: '/login', auth: auth);
    await tester.enterText(field(0), '0300 123');
    await tester.tap(find.text('Code bhejein'));
    await tester.pumpAndSettle();
    expect(auth.codesSent, 0);
    expect(find.textContaining('hindson ka number likhein'), findsOneWidget);
  });

  testWidgets('a failed SMS shows why and can be tried again', (tester) async {
    final auth = FakeAuth()..sendError = LoginError.noInternet;
    await openApp(tester, path: '/login', auth: auth);
    await tester.enterText(field(0), '0300 1234567');
    await tester.tap(find.text('Code bhejein'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Internet nahi chal raha'), findsOneWidget);
    auth.sendError = null;
    await tester.tap(find.text('Code bhejein'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0300-1234567'), findsOneWidget);
  });

  testWidgets('the code can be sent again after 60 seconds', (tester) async {
    final auth = FakeAuth()..phone = '0300-1234567';
    await openApp(tester, path: '/login/otp', auth: auth);
    await tester.tap(find.textContaining('Dobara bhejein'));
    expect(auth.codesSent, 0);
    for (var i = 0; i < 61; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Dobara bhejein'));
    await tester.pumpAndSettle();
    expect(auth.codesSent, 1);
  });

  testWidgets('an empty profile shows what to fix and is not saved', (
    tester,
  ) async {
    await openApp(tester, path: '/profile/setup', database: database);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mehfooz karein'));
    await tester.pumpAndSettle();
    expect(find.text('Apna naam Urdu ya Roman mein likhein'), findsOneWidget);
    expect(find.textContaining('CNIC ke pooray'), findsOneWidget);
    expect(await database.profile(), null);
  });

  testWidgets('the speaker reads Urdu letters for Roman Urdu', (tester) async {
    final speaker = FakeSpeaker();
    await openApp(tester, speaker: speaker);
    await tester.tap(find.byTooltip('Sunein: Apni zabaan chunein'));
    expect(speaker.spoken, ['اپنی زبان چنیں']);
  });

  test('the first page depends on what is already done', () {
    String page(bool language, bool signedIn, bool profile) => firstPage(
      languageChosen: language,
      signedIn: signedIn,
      hasProfile: profile,
    );
    expect(page(false, false, false), '/welcome');
    expect(page(true, false, false), '/login');
    expect(page(true, true, false), '/profile/setup');
    expect(page(true, true, true), '/home');
  });

  for (final language in [romanUrdu, urdu, english]) {
    for (final path in ['/welcome', '/login', '/login/otp', '/profile/setup']) {
      testWidgets('$path fits a small phone with large text in $language', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openApp(
          tester,
          path: path,
          size: const Size(320, 640),
          language: language,
          auth: FakeAuth()..phone = '0300-1234567',
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.byType(DarkhwastButton), findsOneWidget);
      });
    }
  }
}
