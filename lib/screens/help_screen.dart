import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/speaker_button.dart';

// 17 Help and Privacy
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final steps = [l10n.how1, l10n.how2, l10n.how3, l10n.how4];
    final points = {
      LucideIcons.lock: l10n.privacy1,
      LucideIcons.micOff: l10n.privacy2,
      LucideIcons.imageOff: l10n.privacy3,
      LucideIcons.smartphone: l10n.privacy4,
    };

    Widget note(String message) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.attentionTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.info, size: 20, color: AppColors.attention),
          Expanded(child: Text(message, style: text.bodySmall)),
        ],
      ),
    );

    return AppPage(
      title: l10n.helpTitle,
      trailing: SpeakerButton(
        text: l10n.helpTitle,
        onPressed: () => readAloud(
          ref,
          (t) =>
              '${t.how1}۔ ${t.how2}۔ ${t.how3}۔ ${t.how4}۔ ${t.privacy1}۔ ${t.privacy2}۔ ${t.privacy3}۔ ${t.privacy4}۔ ${t.disclaimer} ${t.notGovernment}',
        ),
      ),
      children: [
        note(l10n.notGovernment),
        Text(l10n.howItWorks, style: text.titleLarge),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.primaryTint,
                        child: Text(
                          '${i + 1}',
                          style: text.labelLarge!.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Expanded(child: Text(steps[i], style: text.bodyLarge)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(l10n.yourData, style: text.titleLarge),
        for (final point in points.entries)
          Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(point.key, size: 20, color: AppColors.primary),
              ),
              Expanded(child: Text(point.value, style: text.bodyLarge)),
            ],
          ),
        note(l10n.disclaimer),
      ],
    );
  }
}
