import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/database.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../letter.dart';
import '../ltr_numbers.dart';
import '../services/reminders.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

const followUpDays = 14;

// 12 Where to Submit: how to hand in the letter, then save it as a record.
class SubmitScreen extends ConsumerStatefulWidget {
  const SubmitScreen({super.key, required this.workflowId});

  final String workflowId;

  @override
  ConsumerState<SubmitScreen> createState() => _SubmitScreenState();
}

class _SubmitScreenState extends ConsumerState<SubmitScreen> {
  final _receipt = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _receipt.dispose();
    super.dispose();
  }

  Future<void> _save(bool submitted) async {
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final language = ref.read(languageProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final workflow = await ref.read(
        workflowProvider(widget.workflowId).future,
      );
      final draft = await ref.read(draftProvider(widget.workflowId).future);
      final profile = await ref.read(profileProvider.future);
      if (profile == null) throw StateError('no profile');

      final now = DateTime.now();
      final remindAt = submitted
          ? now.add(const Duration(days: followUpDays))
          : null;
      final letter = buildLetter(
        workflow: workflow,
        draft: draft,
        profile: profile,
        language: language,
        now: now,
      );
      final receipt = _receipt.text.trim();
      final id = await ref
          .read(databaseProvider)
          .addComplaint(
            ComplaintsCompanion.insert(
              workflowId: widget.workflowId,
              month: '${draft.answers['month'] ?? ''}',
              refNo: '${draft.answers['refNo'] ?? ''}',
              letter: jsonEncode([
                for (final part in letter) [part.key, part.urdu],
              ]),
              receipt: Value(receipt.isEmpty ? null : receipt),
              status: submitted ? 'submitted' : 'ready',
              createdAt: now,
              submittedAt: Value(submitted ? now : null),
              remindAt: Value(remindAt),
            ),
          );
      ref.invalidate(complaintsProvider);
      if (remindAt != null) {
        // a reminder that fails must not lose the saved record
        try {
          await ref
              .read(remindersProvider)
              .schedule(id, remindAt, l10n.reminderTitle, l10n.reminderBody);
        } catch (_) {}
      }
      await ref.read(draftProvider(widget.workflowId).notifier).clear();
      router.go(
        submitted ? '/apply/${widget.workflowId}/saved?id=$id' : '/records',
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final steps = [l10n.step1, l10n.step2, l10n.step3];

    return AppPage(
      title: l10n.submitTitle,
      trailing: SpeakerButton(
        text: l10n.submitTitle,
        onPressed: () => readAloud(
          ref,
          (t) =>
              '${t.submitTitle}۔ ${t.step1}۔ ${t.step2}۔ ${t.step3}۔ ${t.escalation}',
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DarkhwastButton(
            label: l10n.submittedSave,
            onPressed: _busy ? null : () => _save(true),
          ),
          TextButton(
            onPressed: _busy ? null : () => _save(false),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text(l10n.notYet),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      LucideIcons.mapPin,
                      color: AppColors.primary,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.officeName, style: text.titleMedium),
                        Text(
                          l10n.officeHint,
                          style: text.bodySmall!.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse('tel:118')),
                icon: const Icon(LucideIcons.phone, size: 18),
                label: Text(ltrNumbers(l10n.call118)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ],
          ),
        ),
        Text(l10n.howTo, style: text.titleLarge),
        for (var i = 0; i < steps.length; i++)
          Row(
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: i == 2
                    ? AppColors.primary
                    : AppColors.primaryTint,
                child: Text(
                  '${i + 1}',
                  style: text.labelLarge!.copyWith(
                    color: i == 2 ? AppColors.card : AppColors.primary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  ltrNumbers(steps[i]),
                  style: i == 2 ? text.titleMedium : text.bodyLarge,
                ),
              ),
            ],
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            spacing: 10,
            children: [
              const Icon(LucideIcons.info, size: 20, color: AppColors.muted),
              Expanded(
                child: Text(ltrNumbers(l10n.escalation), style: text.bodySmall),
              ),
            ],
          ),
        ),
        TextField(
          controller: _receipt,
          decoration: InputDecoration(labelText: l10n.receiptLabel),
        ),
      ],
    );
  }
}
