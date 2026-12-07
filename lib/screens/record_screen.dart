import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../letter.dart';
import '../ltr_numbers.dart';
import '../services/pdf.dart';
import '../services/reminders.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../widgets/tag.dart';
import 'records_screen.dart';
import 'submit_screen.dart';

// 14 Application Detail and Follow-up
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  bool _busy = false;

  Future<void> _pdf(List<LetterPart> parts) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final maker = ref.read(pdfProvider);
    setState(() => _busy = true);
    try {
      final bytes = await maker.make(parts);
      if (bytes == null) throw Exception('no pdf');
      await maker.save(bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pdfFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _changeStatus(Complaint c) async {
    final l10n = AppLocalizations.of(context);
    final status = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.changeStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final s in ['ready', 'submitted', 'solved'])
              ListTile(
                title: Text(statusLabel(s, l10n)),
                trailing: s == c.status ? const Icon(LucideIcons.check) : null,
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (status == null || status == c.status) return;
    final reminders = ref.read(remindersProvider);
    final now = DateTime.now();
    final submittedNow = status == 'submitted' && c.submittedAt == null;
    final remindAt = submittedNow
        ? now.add(const Duration(days: followUpDays))
        : c.remindAt;
    await ref
        .read(databaseProvider)
        .updateComplaint(
          c.copyWith(
            status: status,
            submittedAt: Value(submittedNow ? now : c.submittedAt),
            remindAt: Value(remindAt),
          ),
        );
    ref.invalidate(complaintsProvider);
    try {
      if (status == 'submitted' && remindAt != null && remindAt.isAfter(now)) {
        await reminders.schedule(
          c.id,
          remindAt,
          l10n.reminderTitle,
          l10n.reminderBody,
        );
      } else {
        await reminders.cancel(c.id);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final c = ref.watch(complaintProvider(widget.id)).value;
    final profile = ref.watch(profileProvider).value;
    if (c == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final now = DateTime.now();
    final submitted = c.submittedAt;
    final remindAt = c.remindAt;
    final followUpDue =
        c.status == 'submitted' && remindAt != null && !now.isBefore(remindAt);
    final letter = [
      for (final part in jsonDecode(c.letter))
        LetterPart(part[0], part[1], null),
    ];

    Widget row(String label, Widget value) => Row(
      spacing: 8,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: text.bodySmall!.copyWith(color: AppColors.muted),
          ),
        ),
        Expanded(child: value),
      ],
    );

    Widget event(String title, String? date, {bool due = false}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Icon(
            due ? LucideIcons.bell : LucideIcons.circle,
            size: 14,
            color: due ? AppColors.attention : AppColors.border,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.titleMedium!.copyWith(
                  color: due ? AppColors.attention : AppColors.ink,
                ),
              ),
              if (date != null)
                Text(
                  ltrNumbers(date),
                  style: text.bodySmall!.copyWith(color: AppColors.muted),
                ),
            ],
          ),
        ),
      ],
    );

    return AppPage(
      title: l10n.detailTitle,
      trailing: SpeakerButton(
        text: l10n.detailTitle,
        onPressed: () => readAloud(
          ref,
          (t) =>
              '${complaintTitle(c, t, language)}۔ ${t.status}: ${statusLabel(c.status, t)}',
        ),
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(
                ltrNumbers(complaintTitle(c, l10n, language)),
                style: text.titleLarge,
              ),
              row(
                l10n.referenceNo,
                Text(ltrNumbers(c.refNo), style: text.labelLarge),
              ),
              if (submitted != null)
                row(
                  l10n.submittedOn,
                  Text(
                    ltrNumbers(dayName(submitted, language)),
                    style: text.labelLarge,
                  ),
                ),
              row(l10n.office, Text(l10n.officeShort, style: text.labelLarge)),
              if (c.receipt != null)
                row(
                  l10n.receiptNo,
                  Text(ltrNumbers(c.receipt!), style: text.labelLarge),
                ),
              row(
                l10n.status,
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Tag(
                      statusLabel(c.status, l10n),
                      color: statusColor(c.status),
                    ),
                    TextButton(
                      onPressed: () => _changeStatus(c),
                      child: Text(l10n.change),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Text(l10n.whatHappened, style: text.titleLarge),
        event(l10n.eventMade, dayName(c.createdAt, language)),
        if (submitted != null)
          event(l10n.eventSubmitted, dayName(submitted, language)),
        if (c.status == 'solved') event(l10n.statusSolved, null),
        if (c.status == 'submitted' && remindAt != null)
          event(
            l10n.eventFollowUp,
            dayName(remindAt, language),
            due: followUpDue,
          ),
        if (followUpDue)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.attentionTint,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    const Icon(LucideIcons.bell, color: AppColors.attention),
                    Expanded(
                      child: Text(
                        ltrNumbers(l10n.noAnswerYet),
                        style: text.titleMedium,
                      ),
                    ),
                  ],
                ),
                DarkhwastButton(
                  label: l10n.writeFollowUp,
                  onPressed: _busy
                      ? null
                      : () => _pdf(
                          buildFollowUp(
                            complaint: c,
                            profile: profile,
                            now: now,
                          ),
                        ),
                ),
                Text(ltrNumbers(l10n.escalation), style: text.bodySmall),
              ],
            ),
          ),
        DarkhwastButton.secondary(
          label: l10n.seePdf,
          icon: LucideIcons.file,
          onPressed: _busy ? null : () => _pdf(letter),
        ),
      ],
    );
  }
}
