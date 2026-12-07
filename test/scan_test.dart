import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/services/scanner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile, tapText;
import 'helpers.dart';

Map<String, String> texts(String en) => {'ur': en, 'roman': en, 'en': en};

Map<String, dynamic> field(int id, String printed, String kind, String help) =>
    {
      'id': id,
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
  'direction': 'ltr',
  'fields': [
    field(0, 'Name & Address of the complainant', 'text', 'Your name and home'),
    field(1, 'National Identity card No.', 'cnic', 'Your 13 digit CNIC'),
    field(2, 'Telephone Nos., if any.', 'mobile', 'A number to call you on'),
    field(3, 'Name of the Agency complained against', 'text', 'Write LESCO'),
    field(4, 'Date', 'date', 'The date today'),
    field(5, 'Signature/Thumb Impression', 'signature', 'Sign here'),
  ],
  'blocks': [
    {'type': 'heading', 'text': 'WAFAQI MOHTASIB COMPLAINT FORM', 'field': -1},
    for (var i = 0; i < 4; i++)
      {'type': 'field', 'text': 'Box $i on paper', 'field': i},
    {'type': 'text', 'text': 'I declare the above is true.', 'field': -1},
    {'type': 'field', 'text': 'Date', 'field': 4},
    {'type': 'field', 'text': 'Signature', 'field': 5},
  ],
};

void main() {
  testWidgets('a scanned form is filled in, checked and made into a PDF', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    final scanner = FakeScanner()..form = mohtasibForm;
    final voice = FakeVoice()..words = 'Imran, Gali 3, Lahore';
    final pdf = FakePdf();
    await openApp(
      tester,
      path: '/scan',
      database: database,
      scanner: scanner,
      voice: voice,
      pdf: pdf,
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
    // the answer shows in the box and in the list of all boxes
    expect(find.text('Imran, Gali 3, Lahore'), findsNWidgets(2));

    await tapText(tester, 'Agla khana');
    expect(find.text('35202-1234567-1'), findsWidgets);
    expect(find.text('Aap ki profile se, check karein'), findsOneWidget);
    // letters cannot go into a CNIC box
    await tester.enterText(find.byType(TextField), '3520abc');
    await tester.pumpAndSettle();
    expect(find.text('3520'), findsWidgets);
    expect(find.textContaining('13 hindsay likhein'), findsOneWidget);
    // a half CNIC stops the next button until it is fixed
    await tapText(tester, 'Agla khana');
    expect(find.text('National Identity card No.'), findsWidgets);
    expect(find.textContaining('13 hindsay likhein'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3520212345671');
    await tester.pumpAndSettle();

    await tapText(tester, 'Agla khana');
    await tapText(tester, 'Agla khana');
    await tester.enterText(find.byType(TextField), 'LESCO');
    await tester.pumpAndSettle();
    await tapText(tester, 'Agla khana');

    // the date comes from a calendar, not typing
    expect(find.text('Bol kar likhein'), findsNothing);
    await tester.ensureVisible(find.byType(TextField));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    final ok = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    ).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();
    final today = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${two(today.day)}-${two(today.month)}-${today.year}';
    expect(find.text(date), findsWidgets);

    await tapText(tester, 'Agla khana');
    expect(find.text('Yeh khana khud form par bharein'), findsWidgets);

    await tapText(tester, 'Mukammal');
    expect(find.text('Apne jawab check karein'), findsOneWidget);
    expect(find.text('LESCO'), findsOneWidget);
    expect(find.text('Tabdeel karein'), findsOneWidget);

    // tapping an answer goes back to that box to change it
    await tapText(tester, 'LESCO');
    await tester.enterText(find.byType(TextField), 'WAPDA');
    await tester.pumpAndSettle();
    await tapText(tester, 'Agla khana');
    await tapText(tester, 'Agla khana');
    await tapText(tester, 'Mukammal');

    await tapText(tester, 'Aage chalein');
    expect(find.text('Aap ka bhara hua form'), findsOneWidget);
    expect(find.text('WAFAQI MOHTASIB COMPLAINT FORM'), findsOneWidget);
    expect(find.text('Box 3 on paper'), findsOneWidget);
    expect(find.text('WAPDA'), findsOneWidget);
    expect(find.text('I declare the above is true.'), findsOneWidget);

    await tapText(tester, 'PDF download karein');
    await tapText(tester, 'WhatsApp / print ke liye share karein');
    expect(pdf.saved, 1);
    expect(pdf.shared, 1);
    expect(pdf.forms.first[1], '35202-1234567-1');
    expect(pdf.forms.first[3], 'WAPDA');
    expect(pdf.forms.first[4], date);

    // the back button goes one step back, not out of the form
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Apne jawab check karein'), findsOneWidget);
  });

  testWidgets('a wrong CNIC sends the user back to it before the form', (
    tester,
  ) async {
    final scanner = FakeScanner()..form = mohtasibForm;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();
    await tapText(tester, 'Form ki photo lein');
    await tapText(tester, 'Agla khana');
    await tester.enterText(find.byType(TextField), '3520');
    await tester.pumpAndSettle();
    // jump to the last box from the list, then try to finish
    await tapText(tester, 'Signature/Thumb Impression');
    await tapText(tester, 'Mukammal');
    expect(find.text('Apne jawab check karein'), findsNothing);
    expect(find.text('2/6  National Identity card No.'), findsOneWidget);
  });

  testWidgets('a wrong box can be removed', (tester) async {
    final scanner = FakeScanner()..form = mohtasibForm;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();
    await tapText(tester, 'Form ki photo lein');
    await tapText(tester, 'Yeh khana mere form par nahi');
    expect(find.text('Name & Address of the complainant'), findsNothing);
    expect(find.text('National Identity card No.'), findsWidgets);
    expect(find.text('1/5  National Identity card No.'), findsOneWidget);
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
