import 'package:darkhwast/app.dart';
import 'package:darkhwast/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const screens = {
  '/welcome': '01 Welcome and Language',
  '/login': '02 Phone Login',
  '/login/otp': '03 OTP Verify',
  '/profile/setup': '04 Profile Setup',
  '/home': '05 Home',
  '/apply': '06 Choose Application',
  '/apply/lesco_wrong_bill/q/1': '07 Guided Question',
  '/apply/lesco_wrong_bill/q/1/voice': '08 Voice Input',
  '/apply/lesco_wrong_bill/docs': '09 Documents Checklist',
  '/apply/lesco_wrong_bill/check': '10 Check Report',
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
      final router = createRouter(initialLocation: path);
      await tester.pumpWidget(
        ProviderScope(child: DarkhwastApp(router: router)),
      );
      await tester.pumpAndSettle();
      expect(find.text(name), findsOneWidget);
    });
  });

  testWidgets('the main journey runs from welcome to a saved record', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(child: DarkhwastApp(router: createRouter())),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 14; i++) {
      await tester.tap(find.text('Aage chalein'));
      await tester.pumpAndSettle();
    }
    expect(find.text('14 Application Detail and Follow-up'), findsOneWidget);

    await tester.tap(find.byTooltip('Wapas'));
    await tester.pumpAndSettle();
    expect(find.text('13 My Applications'), findsOneWidget);
  });

  testWidgets('bottom tabs switch screens', (tester) async {
    final router = createRouter(initialLocation: '/home');
    await tester.pumpWidget(ProviderScope(child: DarkhwastApp(router: router)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('16 Settings'), findsOneWidget);
  });
}
