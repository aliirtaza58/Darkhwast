import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../ltr_numbers.dart';
import '../theme.dart';
import 'darkhwast_button.dart';
import 'speaker_button.dart';

class ErrorCard extends StatelessWidget {
  const ErrorCard({
    super.key,
    required this.title,
    required this.userValue,
    required this.correctExample,
    required this.onFix,
    required this.onSpeak,
  });

  final String title;
  final String userValue;
  final String correctExample;
  final VoidCallback onFix;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    Widget line(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$label ',
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
              TextSpan(text: ltrNumbers(value), style: text.labelLarge),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.attention, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.circleAlert,
                size: 22,
                color: AppColors.attention,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: text.titleMedium)),
              SpeakerButton(text: title, onPressed: onSpeak),
            ],
          ),
          const SizedBox(height: 8),
          line(l10n.youWrote, userValue.isEmpty ? l10n.emptyAnswer : userValue),
          line(l10n.correctWay, correctExample),
          DarkhwastButton(label: l10n.fixIt, onPressed: onFix),
        ],
      ),
    );
  }
}
