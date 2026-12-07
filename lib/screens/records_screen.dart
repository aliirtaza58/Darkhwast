import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../widgets/tag.dart';
import 'home_screen.dart';

String complaintTitle(Complaint c, AppLocalizations l10n, Locale language) =>
    c.month.isEmpty
    ? l10n.billComplaint
    : '${l10n.billComplaint} (${monthName(c.month, language)})';

String statusLabel(String status, AppLocalizations l10n) => switch (status) {
  'submitted' => l10n.statusWaiting,
  'solved' => l10n.statusSolved,
  _ => l10n.statusReady,
};

Color statusColor(String status) => switch (status) {
  'submitted' => AppColors.attention,
  'solved' => AppColors.primary,
  _ => AppColors.muted,
};

// 13 My Applications, and 18 when the list is empty.
class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final all = ref.watch(complaintsProvider).value ?? [];
    final shown = all.where(
      (c) => switch (_filter) {
        'open' => c.status != 'solved',
        'solved' => c.status == 'solved',
        _ => true,
      },
    );

    Widget chip(String key, String label) {
      final selected = _filter == key;
      return ChoiceChip(
        label: Text(ltrNumbers(label)),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = key),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        labelStyle: text.labelLarge!.copyWith(
          color: selected ? AppColors.card : AppColors.muted,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      );
    }

    final newButton = DarkhwastButton(
      label: l10n.newApplication,
      icon: LucideIcons.plus,
      onPressed: () => context.push('/apply/$lescoWorkflow/q/1'),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.myApplications, style: text.headlineSmall),
                  ),
                  SpeakerButton(
                    text: l10n.myApplications,
                    onPressed: () => readAloud(
                      ref,
                      (t) => all.isEmpty
                          ? '${t.noApplications}۔ ${t.noApplicationsHint}'
                          : t.myApplications,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Wrap(
                spacing: 8,
                children: [
                  chip('all', l10n.filterAll(all.length)),
                  chip('open', l10n.filterOpen),
                  chip('solved', l10n.filterSolved),
                ],
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          spacing: 12,
                          children: [
                            const CircleAvatar(
                              radius: 64,
                              backgroundColor: AppColors.primaryTint,
                              child: Icon(
                                LucideIcons.inbox,
                                size: 56,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              l10n.noApplications,
                              style: text.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              l10n.noApplicationsHint,
                              style: text.bodyLarge!.copyWith(
                                color: AppColors.muted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            newButton,
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                      children: [
                        for (final c in shown)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _RecordCard(complaint: c),
                          ),
                      ],
                    ),
            ),
            if (all.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: newButton,
              ),
          ],
        ),
      ),
    );
  }
}

class _RecordCard extends ConsumerWidget {
  const _RecordCard({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final c = complaint;
    final submitted = c.submittedAt;
    final remindAt = c.remindAt;
    final line = submitted != null
        ? '${l10n.submittedOn}: ${dayName(submitted, language)}'
              '${c.receipt == null ? '' : '  •  ${l10n.receiptNo} ${c.receipt}'}'
        : '${l10n.madeOn}: ${dayName(c.createdAt, language)}';

    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/records/${c.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Row(
                spacing: 12,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      LucideIcons.zap,
                      color: AppColors.primary,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ltrNumbers(complaintTitle(c, l10n, language)),
                          style: text.titleMedium,
                        ),
                        Text(
                          ltrNumbers(line),
                          style: text.bodySmall!.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Tag(
                    statusLabel(c.status, l10n),
                    color: statusColor(c.status),
                  ),
                  if (c.status == 'submitted' && remindAt != null)
                    Text(
                      ltrNumbers(l10n.reminderOn(dayName(remindAt, language))),
                      style: text.bodySmall!.copyWith(
                        color: AppColors.attention,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
