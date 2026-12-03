import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: shell.goBranch,
        destinations: [
          NavigationDestination(
            icon: const Icon(LucideIcons.house),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.folder),
            label: l10n.navRecords,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.slidersHorizontal),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
