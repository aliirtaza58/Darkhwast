import 'dart:convert';

import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/data/draft.dart';
import 'package:darkhwast/language.dart';
import 'package:darkhwast/letter.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile;
import 'helpers.dart';

const answers = {
  'refNo': '12112531234567',
  'month': '2026-11',
  'billedAmount': 18000,
  'usualAmount': 6000,
  'issue': 'Meter reading <b>ghalat</b> likhi gayi',
  'hasPreviousBill': true,
};

DraftRow draftRow(Map<String, Object?> answers) => DraftRow(
  workflowId: 'lesco_wrong_bill',
  answers: jsonEncode(answers),
  pending: '[]',
  ticks: jsonEncode(['currentBill', 'cnicCopy']),
  step: 6,
  updatedAt: DateTime(2026, 12, 7),
);

void main() {
  final workflow = loadWorkflow('lesco_wrong_bill');
  final draft = Draft(answers: answers, ticks: {'currentBill', 'cnicCopy'});

  test('the template has every answer in its place', () {
    final parts = buildLetter(
      workflow: workflow,
      draft: draft,
      profile: profile,
      language: romanUrdu,
      now: DateTime(2026, 12, 7),
    );
    final all = parts.map((p) => p.urdu).join('\n');
    expect(all, contains('12112531234567'));
    expect(all, contains('نومبر 2026'));
    expect(all, contains('18000 روپے'));
    expect(all, contains('6000 روپے'));
    expect(all, contains('عمران احمد'));
    expect(all, contains('35202-1234567-1'));
    expect(all, contains('7 دسمبر 2026'));
    expect(all, contains('منسلکات'));
    expect(parts.every((p) => p.meaning != null), isTrue);
    expect(
      parts.firstWhere((p) => p.key == 'body').meaning,
      contains('November 2026'),
    );
  });

  test('an edited paragraph replaces the template one', () {
    final parts = buildLetter(
      workflow: workflow,
      draft: Draft(answers: {...answers, editKey('request'): 'میری درخواست'}),
      profile: profile,
      language: english,
      now: DateTime(2026, 12, 7),
    );
    final request = parts.firstWhere((p) => p.key == 'request');
    expect(request.urdu, 'میری درخواست');
    expect(request.meaning, isNull);
  });

  test('a skipped usual bill leaves no empty amount', () {
    final parts = buildLetter(
      workflow: workflow,
      draft: Draft(answers: {...answers, 'usualAmount': ''}),
      profile: profile,
      language: romanUrdu,
      now: DateTime(2026, 12, 7),
    );
    expect(
      parts.firstWhere((p) => p.key == 'body').urdu,
      isNot(contains('جبکہ')),
    );
  });

  test('changing an answer drops edited paragraphs', () async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(
          AppDatabase(NativeDatabase.memory()),
        ),
      ],
    );
    addTearDown(container.dispose);
    final draft = container.read(draftProvider('lesco_wrong_bill').notifier);
    await draft.answer(editKey('body'), 'پرانا');
    await draft.answer('billedAmount', 15000);
    final now = await container.read(draftProvider('lesco_wrong_bill').future);
    expect(now.answers.containsKey(editKey('body')), isFalse);
    expect(now.answers['billedAmount'], 15000);
  });

  test('the PDF html escapes what the user typed', () {
    final html = letterHtml([
      const LetterPart('body', 'Meter <b>ghalat</b> & "x"', null),
    ], 'FONT');
    expect(html, contains('&lt;b&gt;ghalat&lt;/b&gt; &amp; &quot;x&quot;'));
    expect(html, isNot(contains('<b>ghalat')));
    expect(html, contains('dir="rtl"'));
    expect(html, contains('margin: 2.5cm'));
    expect(html, contains('base64,FONT'));
  });

  testWidgets('the preview shows the letter and makes the PDF', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await database.saveDraft(draftRow(answers));
    final pdf = FakePdf();
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/preview',
      database: database,
      pdf: pdf,
    );
    await tester.pumpAndSettle();

    expect(find.text('Darkhwast dekhein'), findsOneWidget);
    expect(find.textContaining('12112531234567'), findsWidgets);
    expect(find.textContaining('November 2026'), findsNothing);
    await tester.tap(find.text('Roman matlab ke sath'));
    await tester.pumpAndSettle();
    expect(find.textContaining('November 2026'), findsWidgets);

    await tester.tap(find.text('PDF download karein'));
    await tester.pumpAndSettle();
    expect(pdf.saved, 1);
    await tester.ensureVisible(
      find.text('WhatsApp / print ke liye share karein'),
    );
    await tester.tap(find.text('WhatsApp / print ke liye share karein'));
    await tester.pumpAndSettle();
    expect(pdf.shared, 1);
    expect(pdf.made.last.length, 7);
  });

  testWidgets('a paragraph can be changed and changed back', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await database.saveDraft(draftRow(answers));
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/preview',
      database: database,
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Kuch badalna hai? Yahan tap karein'));
    await tester.tap(find.text('Kuch badalna hai? Yahan tap karein'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('لہٰذا'));
    await tester.tap(find.textContaining('لہٰذا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'نیا پیراگراف');
    await tester.tap(find.text('Mehfooz karein'));
    await tester.pumpAndSettle();
    expect(find.text('نیا پیراگراف'), findsOneWidget);

    await tester.ensureVisible(find.text('نیا پیراگراف'));
    await tester.tap(find.text('نیا پیراگراف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asal wapas layein'));
    await tester.pumpAndSettle();
    expect(find.text('نیا پیراگراف'), findsNothing);
    expect(find.textContaining('لہٰذا'), findsOneWidget);
  });
}
