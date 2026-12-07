import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';

// 20 Complaint Saved
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final c = ref.watch(complaintProvider(id)).value;
    final submitted = c?.submittedAt;
    final remindAt = c?.remindAt;

    Widget row(String label, String value) => Row(
      spacing: 8,
      children: [
        Text(label, style: text.bodySmall!.copyWith(color: AppColors.muted)),
        Expanded(
          child: Text(
            ltrNumbers(value),
            style: text.labelLarge,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: AppPage(
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DarkhwastButton(
              label: l10n.seeMyApplications,
              onPressed: () => context.go('/records'),
            ),
            TextButton(
              onPressed: () => context.go('/home'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              child: Text(l10n.goHome),
            ),
          ],
        ),
        children: [
          const SizedBox(height: 40),
          const Center(
            child: CircleAvatar(
              radius: 64,
              backgroundColor: AppColors.primaryTint,
              child: Icon(
                LucideIcons.check,
                size: 60,
                color: AppColors.primary,
              ),
            ),
          ),
          Text(
            l10n.savedTitle,
            style: text.headlineSmall,
            textAlign: TextAlign.center,
          ),
          if (remindAt != null)
            Text(
              ltrNumbers(l10n.savedRemind(dayName(remindAt, language))),
              style: text.bodyLarge!.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
          if (c != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                spacing: 10,
                children: [
                  if (c.receipt != null) row(l10n.receiptNo, c.receipt!),
                  if (submitted != null)
                    row(l10n.submittedOn, dayName(submitted, language)),
                  row(l10n.office, l10n.officeShort),
                  if (remindAt != null)
                    row(l10n.reminder, dayName(remindAt, language)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
