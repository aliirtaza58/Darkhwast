import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/services/scanner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apply_test.dart' show profile, tapText;
import 'helpers.dart';

void main() {
  test('matches printed labels to boxes in form order', () {
    expect(
      matchFields([
        'LESCO',
        'Name of Applicant',
        "Father's / Husband's Name",
        'C.N.I.C No',
        'CNIC No.',
        'Reference No.',
        'Mobile No',
        'Signature / Thumb',
      ]),
      ['name', 'father', 'cnic', 'reference', 'mobile', 'signature'],
    );
  });

  test('a later father line does not become the name box', () {
    expect(matchFields(["Father's Name", "Father's Name"]), ['father']);
    expect(matchFields(['Technical clinic']), isEmpty);
  });

  testWidgets('a scanned form explains its boxes and fills them in', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    await database.saveProfile(profile);
    final scanner = FakeScanner()
      ..lines = ['Complaint Form', 'Name', 'CNIC No', 'Signature'];
    final voice = FakeVoice()..words = 'Ahmed Ali';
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
    expect(find.text('Photo se parha gaya, check karein'), findsOneWidget);
    expect(find.text('Imran Ahmed'), findsOneWidget);
    expect(find.text('Aap ki profile se, check karein'), findsOneWidget);

    await tapText(tester, 'Bol kar likhein');
    expect(find.text('Ahmed Ali'), findsOneWidget);

    await tapText(tester, 'Agla khana');
    await tester.enterText(find.byType(TextField), '3520');
    await tester.pumpAndSettle();
    expect(find.textContaining('13 hindsay likhein'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3520212345671');
    await tester.pumpAndSettle();
    expect(find.textContaining('13 hindsay likhein'), findsNothing);

    await tapText(tester, 'Agla khana');
    expect(find.text('Yeh khana khud form par bharein'), findsOneWidget);
    await tapText(tester, 'Mukammal');
    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.textContaining('35202-1234567-1'), findsOneWidget);
    expect(find.byTooltip('Copy'), findsNWidgets(2));
  });

  testWidgets('a photo with no known boxes gives tips and the usual boxes', (
    tester,
  ) async {
    final scanner = FakeScanner()..lines = ['درخواست فارم'];
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();

    await tapText(tester, 'Form ki photo lein');
    expect(find.text('Is photo se khane nahi parh sakay'), findsOneWidget);
    await tapText(tester, 'Aam LESCO khane dekhein');
    expect(find.text('Photo se parha gaya, check karein'), findsNothing);
    expect(find.textContaining('Imran Ahmed'), findsOneWidget);
    await tapText(tester, 'Agla khana');
    await tapText(tester, 'Agla khana');
    expect(find.textContaining('35202-1234567-1'), findsOneWidget);
  });

  testWidgets('cancelling the camera goes back to the start', (tester) async {
    final scanner = FakeScanner()..lines = null;
    await openApp(tester, path: '/scan', scanner: scanner);
    await tester.pumpAndSettle();
    await tapText(tester, 'Form ki photo lein');
    expect(find.text('Form ki photo lein'), findsOneWidget);
  });
}
