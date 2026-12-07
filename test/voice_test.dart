import 'package:darkhwast/services/voice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('spoken amount words become digits in the answer box', (
    tester,
  ) async {
    final voice = FakeVoice()..words = 'atharah hazaar paanch sau';
    await openApp(tester, path: '/apply/lesco_wrong_bill/q/3', voice: voice);
    await tester.pumpAndSettle();
    await tapText(tester, 'Dabayein aur bolein');
    expect(find.text('Bol kar batayein'), findsOneWidget);
    expect(find.text('18500'), findsOneWidget);

    await tapText(tester, 'Theek hai');
    // back on the question, with the words in the box but not saved yet
    expect(find.text('Bill par kitni raqam likhi hai?'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '18500');
  });

  testWidgets('the user can correct the words before using them', (
    tester,
  ) async {
    final voice = FakeVoice()..words = 'meter reading galat';
    await openApp(tester, path: '/apply/lesco_wrong_bill/q/5', voice: voice);
    await tester.pumpAndSettle();
    await tapText(tester, 'Dabayein aur bolein');
    await tester.enterText(
      find.byType(TextField),
      'Meter reading ghalat likhi gayi',
    );
    await tester.pump();
    await tapText(tester, 'Theek hai');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Meter reading ghalat likhi gayi');
  });

  testWidgets('silence shows the error page with try again and type', (
    tester,
  ) async {
    final voice = FakeVoice();
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/q/1/voice',
      voice: voice,
    );
    await tester.pumpAndSettle();
    expect(find.text('Samajh nahi aaya'), findsOneWidget);
    expect(find.textContaining('bina internet'), findsOneWidget);

    voice.words = 'baarah gyaarah';
    await tapText(tester, 'Dobara bolein');
    expect(voice.listens, 2);
    expect(find.text('1211'), findsOneWidget);
  });

  testWidgets('no mic permission offers typing instead', (tester) async {
    final voice = FakeVoice()..error = VoiceError.noPermission;
    await openApp(tester, path: '/apply/lesco_wrong_bill/q/1', voice: voice);
    await tester.pumpAndSettle();
    await tapText(tester, 'Dabayein aur bolein');
    expect(find.text('Mic ki ijazat nahi mili'), findsOneWidget);
    await tapText(tester, 'Likh kar batayein');
    expect(find.text('Bill ka reference number kya hai?'), findsOneWidget);
  });

  testWidgets('a phone without speech recognition only offers typing', (
    tester,
  ) async {
    final voice = FakeVoice()..error = VoiceError.notAvailable;
    await openApp(
      tester,
      path: '/apply/lesco_wrong_bill/q/1/voice',
      voice: voice,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Is phone par awaaz se likhna nahi chalta'),
      findsOneWidget,
    );
    expect(find.text('Dobara bolein'), findsNothing);
  });

  testWidgets('the month and yes or no questions have no mic', (tester) async {
    await openApp(tester, path: '/apply/lesco_wrong_bill/q/2');
    await tester.pumpAndSettle();
    expect(find.text('Dabayein aur bolein'), findsNothing);
  });
}
