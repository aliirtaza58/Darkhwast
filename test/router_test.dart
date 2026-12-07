import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const screens = {
  '/welcome': 'Apni zabaan chunein',
  '/login': 'Apna mobile number likhein',
  '/login/otp': 'SMS mein aaya code likhein',
  '/profile/setup': 'Apni maloomat',
  '/home': 'Aap kya karna chahte hain?',
  '/apply': 'Darkhwast ki qisam',
  '/apply/lesco_wrong_bill/q/1': 'Bill ka reference number kya hai?',
  '/apply/lesco_wrong_bill/q/1/voice': 'Bol kar batayein',
  '/apply/lesco_wrong_bill/docs': 'Zaroori kaghzaat',
  '/apply/lesco_wrong_bill/check': 'Darkhwast check karein',
  '/apply/lesco_wrong_bill/preview': '11 Preview and Edit',
  '/apply/lesco_wrong_bill/submit': '12 Where to Submit',
  '/records': '13 My Applications',
  '/records/1': '14 Application Detail and Follow-up',
  '/scan': '15 Scan Form and Explain',
  '/settings': '16 Settings',
  '/settings/help': '17 Help and Privacy',
  '/apply/lesco_wrong_bill/saved': '20 Complaint Saved',
};

void main() {
  screens.forEach((path, name) {
    testWidgets('$path opens $name', (tester) async {
      await openApp(tester, path: path);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(name), findsOneWidget);
    });
  });

  testWidgets('the placeholder journey runs from preview to a saved record', (
    tester,
  ) async {
    await openApp(tester, path: '/apply/lesco_wrong_bill/preview');
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Aage chalein'));
      await tester.pumpAndSettle();
    }
    expect(find.text('14 Application Detail and Follow-up'), findsOneWidget);

    await tester.tap(find.byTooltip('Wapas'));
    await tester.pumpAndSettle();
    expect(find.text('13 My Applications'), findsOneWidget);
  });

  testWidgets('bottom tabs switch screens', (tester) async {
    await openApp(tester, path: '/home');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('16 Settings'), findsOneWidget);
  });
}
