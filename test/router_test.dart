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
  '/apply/lesco_wrong_bill/submit': 'Kahan jama karein?',
  '/records': 'Meri Darkhwastein',
  '/scan': 'Form samjhein',
  '/settings': 'Settings',
  '/settings/help': 'Madad aur hifazat',
};

void main() {
  screens.forEach((path, name) {
    testWidgets('$path opens $name', (tester) async {
      await openApp(tester, path: path);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(name), findsWidgets);
    });
  });

  testWidgets('bottom tabs switch screens', (tester) async {
    await openApp(tester, path: '/home');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Darkhwastein'));
    await tester.pumpAndSettle();
    expect(find.text('Abhi koi darkhwast nahi'), findsOneWidget);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('Zabaan aur awaaz'), findsOneWidget);
  });
}
