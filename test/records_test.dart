import 'package:darkhwast/data/database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile;
import 'helpers.dart';
import 'letter_test.dart' show answers, draftRow;

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a handed in letter is saved with a reminder', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await database.saveDraft(draftRow(answers));
    final reminders = FakeReminders();
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/preview',
      database: database,
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    await tapText(tester, 'Aage: kahan jama karein?');
    expect(find.text('Kahan jama karein?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '4521');
    await tapText(tester, 'Jama kar di, save karein');

    expect(find.text('Darkhwast save ho gayi'), findsOneWidget);
    expect(find.textContaining('4521'), findsOneWidget);
    expect(reminders.scheduled.length, 1);
    final days = reminders.scheduled.values.first
        .difference(DateTime.now())
        .inDays;
    expect(days, 13);
    // the draft is cleared once the application is saved
    expect(await database.draft('lesco_wrong_bill'), isNull);

    await tapText(tester, 'Meri Darkhwastein dekhein');
    expect(find.textContaining('Bijli bill shikayat'), findsOneWidget);
    expect(find.text('LESCO ke jawab ka intezar'), findsOneWidget);
    expect(find.textContaining('Sab'), findsOneWidget);

    await tapText(tester, 'LESCO ke jawab ka intezar');
    expect(find.text('Darkhwast ki tafseel'), findsOneWidget);
    expect(find.textContaining('12112531234567'), findsOneWidget);
    await tapText(tester, 'Badlein');
    await tapText(tester, 'Hal ho gaya');
    expect(find.text('Hal ho gaya'), findsWidgets);
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('not handed in yet is saved as ready', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await database.saveDraft(draftRow(answers));
    final reminders = FakeReminders();
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/submit',
      database: database,
      reminders: reminders,
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Abhi nahi, baad mein');
    expect(find.text('Tayyar, jama nahi hui'), findsOneWidget);
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('the follow-up letter shows after 14 days', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    final past = DateTime.now().subtract(const Duration(days: 15));
    final id = await database.addComplaint(
      ComplaintsCompanion.insert(
        workflowId: 'lesco_wrong_bill',
        month: '2026-11',
        refNo: '12112531234567',
        letter: '[["to","بخدمت"]]',
        status: 'submitted',
        createdAt: past,
        submittedAt: Value(past),
        remindAt: Value(past.add(const Duration(days: 14))),
      ),
    );
    final pdf = FakePdf();
    await openApp(tester, path: '/records/$id', database: database, pdf: pdf);
    await tester.pumpAndSettle();
    expect(find.textContaining('Jawab nahi aaya'), findsOneWidget);
    await tapText(tester, 'Follow-up darkhwast likhein');
    expect(pdf.saved, 1);
    expect(pdf.made.last.first.urdu, contains('ایکسین'));
  });

  testWidgets('an empty list shows the empty state', (tester) async {
    await openApp(tester, path: '/records');
    await tester.pumpAndSettle();
    expect(find.text('Abhi koi darkhwast nahi'), findsOneWidget);
    expect(find.text('Sab (0)'), findsOneWidget);
  });
}
