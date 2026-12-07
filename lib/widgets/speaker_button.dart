import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';

// Hidden when read-aloud is turned off in settings.
class SpeakerButton extends ConsumerWidget {
  const SpeakerButton({super.key, required this.text, required this.onPressed});

  // What will be read aloud. TalkBack says it too, so each button is different.
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(settingProvider('readAloud')).value == 'off') {
      return const SizedBox.shrink();
    }
    return IconButton(
      onPressed: onPressed,
      tooltip: '${AppLocalizations.of(context).listen}: $text',
      icon: const Icon(LucideIcons.volume2, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primaryTint,
        foregroundColor: AppColors.primary,
        fixedSize: const Size(44, 44),
      ),
    );
  }
}
