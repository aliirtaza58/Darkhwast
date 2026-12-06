import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_header.dart';

// A screen with a header, scrolling content and buttons fixed at the bottom.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.trailing,
    required this.children,
    this.bottom,
  });

  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (title != null) AppHeader(title: title, trailing: trailing),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s2,
                  children: children,
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}
