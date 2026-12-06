import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/language.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const profile = Profile(
  id: 1,
  nameUr: 'عمران احمد',
  nameRoman: 'Imran Ahmed',
  cnic: '35202-1234567-1',
  phone: '0300-1234567',
  city: 'lahore',
);

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> answer(WidgetTester tester, String value) async {
  await tester.enterText(find.byType(TextField), value);
  await tapText(tester, 'Agla');
}

void main() {
  testWidgets('a full application reaches a clean check report', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await openApp(tester, path: '/home', database: database);
    await tester.pumpAndSettle();

    await tapText(tester, 'Nayi Darkhwast');
    await tapText(tester, 'Bijli ka bill ghalat hai');
    expect(find.text('Sawal 1 / 5'), findsOneWidget);

    // an empty required answer is not accepted
    await tapText(tester, 'Agla');
    expect(find.textContaining('Jawab likhein'), findsOneWidget);
    await answer(tester, '12112531234567');

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownMenuItem<String>).at(1).last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Agla');

    await answer(tester, '18000');
    await answer(tester, '6000');
    // the usual bill makes the previous bill question appear
    expect(find.text('Sawal 5 / 6'), findsOneWidget);
    await answer(tester, 'Meter reading ghalat likhi gayi hai');
    await tapText(tester, 'Haan');
    await tapText(tester, 'Agla');

    expect(find.text('2 / 2 zaroori kaghzaat tayyar'), findsNothing);
    await tapText(tester, 'Is mahine ka bill');
    await tapText(tester, 'Shanakhti card (CNIC)');
    expect(
      find.textContaining('2 / 2 zaroori kaghzaat tayyar'),
      findsOneWidget,
    );
    expect(find.text('Pichhla bill'), findsOneWidget);
    await tapText(tester, 'Aage chalein');

    expect(find.text('Sab theek hai'), findsOneWidget);
    final pdf = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('PDF download karein'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(pdf.onPressed, isNotNull);
  });

  testWidgets('a skipped answer is fixed from the check report', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/q/1',
      database: database,
      language: english,
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Not sure / Later');
    expect(find.text('Question 2 of 5'), findsOneWidget);

    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/check',
      database: database,
      language: english,
    );
    await tester.pumpAndSettle();
    expect(find.text('Reference number is missing'), findsOneWidget);
    final pdf = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Download the PDF'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(pdf.onPressed, isNull);

    // the first card is the reference number, the others are documents
    await tester.tap(find.text('Fix it').first);
    await tester.pumpAndSettle();
    expect(
      find.text('What is the reference number on the bill?'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '12112531234567');
    await tapText(tester, 'Next');
    // back on the report, with the reference number fixed
    expect(find.text('Check your application'), findsOneWidget);
    expect(find.text('Reference number is missing'), findsNothing);
  });

  testWidgets('home offers to continue an unfinished application', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/q/1',
      database: database,
    );
    await tester.pumpAndSettle();
    await answer(tester, '12112531234567');

    await openApp(tester, path: '/home', database: database);
    await tester.pumpAndSettle();
    await tapText(tester, 'Adhoori darkhwast');
    expect(find.text('Kis mahine ka bill ghalat hai?'), findsOneWidget);

    await openApp(tester, path: '/home', database: database);
    await tester.pumpAndSettle();
    await tapText(tester, 'Mita kar nayi shuru karein');
    expect(find.text('Adhoori darkhwast'), findsNothing);
  });

  testWidgets('search hides workflows that do not match', (tester) async {
    await openApp(tester, path: '/apply');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'gas');
    await tester.pumpAndSettle();
    expect(find.text('Gas ka bill ghalat hai'), findsOneWidget);
    expect(find.text('Bijli ka bill ghalat hai'), findsNothing);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Kuch nahi mila'), findsOneWidget);
  });
}
