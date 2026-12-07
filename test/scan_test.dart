import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/services/scanner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile, tapText;
import 'helpers.dart';

Map<String, String> texts(String en) => {'ur': en, 'roman': en, 'en': en};

Map<String, dynamic> field(String printed, String kind, String help) => {
  'printed': printed,
  'label': texts(printed),
  'help': texts(help),
  'example': '',
  'kind': kind,
};

// What Gemini might send back for the Wafaqi Mohtasib complaint form.
final mohtasibForm = {
  'title': texts('Complaint to the Wafaqi Mohtasib'),
  'purpose': texts('Complain about a government office that did not help you'),
  'fields': [
    field('Name & Address of the complainant', 'text', 'Your name and home'),
    field('National Identity card No.', 'cnic', 'Your 13 digit CNIC'),
    field('Telephone Nos., if any.', 'mobile', 'A number to call you on'),
    field('Name of the Agency complained against', 'text', 'Write LESCO'),
    field('Signature/Thumb Impression', 'signature', 'Sign here'),
  ],
};

void main() {
  testWidgets('a scanned form shows its own boxes and fills them in', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    final scanner = FakeScanner()..form = mohtasibForm;
    final voice = FakeVoice()..words = 'Imran, Gali 3, Lahore';
    await openApp(
      tester,
      path: '/scan',
      database: database,
      scanner: scanner,
      voice: voice,
    );
    await tester.pumpAndSettle();

    await tapText(tester, 'Form ki photo lein');
    expect(scanner.scans, 1);
    expect(find.text('Complaint to the Wafaqi Mohtasib'), findsOneWidget);
    expect(find.text('Computer ki wazahat, check karein'), findsOneWidget);
    // the boxes come from the photo, not from the LESCO guide
    expect(find.text('Name of the Agency complained against'), findsWidgets);
    expect(find.textContaining('Applicant name'), findsNothing);

    await tapText(tester, 'Bol kar likhein');
    expect(find.text('Imran, Gali 3, Lahore'), findsOneWidget);

    await tapText(tester, 'Agla khana');
    expect(find.text('35202-1234567-1'), findsOneWidget);
    expect(find.text('Aap ki profile se, check karein'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3520');
    await tester.pumpAndSettle();
    expect(find.textContaining('13 hindsay likhein'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3520212345671');
    await tester.pumpAndSettle();

    await tapText(tester, 'Agla khana');
    await tapText(tester, 'Agla khana');
    await tester.enterText(find.byType(TextField), 'LESCO');
    await tester.pumpAndSettle();
    await tapText(tester, 'Agla khana');
    expect(find.text('Yeh khana khud form par bharein'), findsOneWidget);

    await tapText(tester, 'Mukammal');
    expect(find.text('Imran, Gali 3, Lahore'), findsOneWidget);
    expect(find.textContaining('35202-1234567-1'), findsOneWidget);
    expect(find.text('LESCO'), findsOneWidget);
    expect(find.byTooltip('Copy'), findsNWidgets(4));
  });

  testWidgets('a wrong box can be removed', (tester) async {
    final scanner = FakeScanner()..form = mohtasibForm;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();
    await tapText(tester, 'Form ki photo lein');
    await tapText(tester, 'Yeh khana mere form par nahi');
    expect(find.text('Name & Address of the complainant'), findsNothing);
    expect(find.text('National Identity card No.'), findsWidgets);
  });

  testWidgets('each error has its own message and the usual boxes stay', (
    tester,
  ) async {
    final scanner = FakeScanner()..error = ScanError.noInternet;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();

    await tapText(tester, 'Form ki photo lein');
    expect(find.text('Form parhne ke liye internet chahiye'), findsOneWidget);

    scanner.error = ScanError.notAForm;
    await tapText(tester, 'Dobara photo lein');
    expect(find.text('Is photo mein koi form nahi mila'), findsOneWidget);

    await tapText(tester, 'Aam LESCO khane dekhein');
    expect(find.text('Computer ki wazahat, check karein'), findsNothing);
    expect(find.textContaining('Imran Ahmed'), findsOneWidget);
  });

  testWidgets('cancelling the camera goes back to the start', (tester) async {
    final scanner = FakeScanner()..form = null;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();
    await tapText(tester, 'Form ki photo lein');
    expect(find.text('Form ki photo lein'), findsOneWidget);
  });
}
