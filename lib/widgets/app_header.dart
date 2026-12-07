import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (context.canPop())
            IconButton(
              // maybePop lets a screen with steps go back one step first
              onPressed: () => Navigator.maybePop(context),
              tooltip: AppLocalizations.of(context).back,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(
                rtl ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
              ),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
