import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/app_header.dart';
import '../widgets/darkhwast_button.dart';

// Stands in for a Figma screen until its phase is built.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.name, this.next});

  final String name;
  final String? next;

  @override
  Widget build(BuildContext context) {
    final path = next;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(title: name),
            const Spacer(),
            if (path != null)
              Padding(
                padding: const EdgeInsets.all(AppSpace.s3),
                child: DarkhwastButton(
                  label: AppLocalizations.of(context).next,
                  // tabs replace the page stack, other pages go on top of it
                  onPressed: () => path == '/home' || path == '/records'
                      ? context.go(path)
                      : context.push(path),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
