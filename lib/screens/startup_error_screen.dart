import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/darkhwast_button.dart';

// Shown when the saved data cannot be opened at start. The language is not
// known yet, so the message is written in all three languages.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(urduScript: false),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s2,
              children: [
                const Text(
                  'ایپ اپنا محفوظ ڈیٹا نہیں کھول سکی۔ دوبارہ کوشش کریں۔',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: nastaliq,
                    fontSize: 18,
                    height: 2,
                  ),
                ),
                const Text(
                  'App apna mehfooz data nahi khol saki. Dobara koshish karein.',
                  style: TextStyle(fontSize: 18),
                ),
                const Text(
                  'The app could not open its saved data. Please try again.',
                  style: TextStyle(fontSize: 18),
                ),
                DarkhwastButton(label: 'Try again', onPressed: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
