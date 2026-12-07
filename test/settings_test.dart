import 'package:darkhwast/data/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile;
import 'helpers.dart';
import 'letter_test.dart' show answers, draftRow;

void main() {
  testWidgets('read-aloud can be turned off and text made bigger', (
    tester,
  ) async {
    await openApp(tester, path: '/settings');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sunein: Settings'), findsOneWidget);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sunein: Settings'), findsNothing);

    await tester.ensureVisible(find.text('Likhai ka size'));
    await tester.tap(find.text('Likhai ka size'));
    await tester.pumpAndSettle();
    expect(find.text('Bara'), findsOneWidget);
    final context = tester.element(find.text('Likhai ka size'));
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(11.5, 0.01));

    await tester.ensureVisible(find.text('Awaaz ki raftaar'));
    await tester.tap(find.text('Awaaz ki raftaar'));
    await tester.pumpAndSettle();
    expect(find.text('Aahista'), findsOneWidget);
  });

  testWidgets('delete all my data empties the phone and the account', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await database.saveDraft(draftRow(answers));
    final auth = FakeAuth()..signedIn = true;
    final reminders = FakeReminders()..scheduled[1] = DateTime(2027);
    await openApp(
      tester,
      path: '/settings',
      database: database,
      auth: auth,
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sara data delete karein'));
    await tester.tap(find.text('Sara data delete karein'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haan, sab delete karein'));
    await tester.pumpAndSettle();

    expect(await database.profile(), isNull);
    expect(await database.draft('lesco_wrong_bill'), isNull);
    expect(auth.deleted, isTrue);
    expect(reminders.scheduled, isEmpty);
    expect(find.text('Apni zabaan chunein'), findsOneWidget);
  });

  testWidgets('help says the app is not from the government', (tester) async {
    await openApp(tester, path: '/settings/help');
    await tester.pumpAndSettle();
    expect(find.textContaining('sarkari idare'), findsOneWidget);
    expect(find.textContaining('qanooni mashwara nahi'), findsOneWidget);
  });

  testWidgets('the form guide moves between boxes', (tester) async {
    await openApp(tester, path: '/scan');
    await tester.pumpAndSettle();
    expect(find.textContaining('35202-1234567-1'), findsOneWidget);
    await tester.tap(find.text('Agla khana'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12 11253 1234567'), findsOneWidget);
  });
}
