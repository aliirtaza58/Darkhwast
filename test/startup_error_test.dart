import 'package:darkhwast/screens/startup_error_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the start error page offers to try again', (tester) async {
    var tries = 0;
    await tester.pumpWidget(StartupErrorApp(onRetry: () => tries++));
    expect(
      find.textContaining('could not open its saved data'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    expect(tries, 1);
  });
}
