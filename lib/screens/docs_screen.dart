import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../widgets/tag.dart';
import '../workflow.dart';

// 09 Documents Checklist
class DocsScreen extends ConsumerWidget {
  const DocsScreen({super.key, required this.workflowId, this.fixing = false});

  final String workflowId;
  final bool fixing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final workflow = ref.watch(workflowProvider(workflowId)).value;
    final draft = ref.watch(draftProvider(workflowId)).value;
    if (workflow == null || draft == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final docs = workflow.visibleDocs(draft.answers);
    final required = docs.where((d) => d.level == 'required').toList();
    final done = required.where((d) => draft.ticks.contains(d.key)).length;
    // generated code puts the placeholders in alphabetical order
    final source = l10n.docsSource(
      dayName(workflow.lastReviewed, language),
      pick(workflow.source, language),
    );

    return AppPage(
      title: l10n.docsTitle,
      trailing: SpeakerButton(
        text: l10n.docsTitle,
        onPressed: () =>
            readAloud(ref, (t) => '${t.docsTitle}۔ ${t.docsIntro}'),
      ),
      bottom: DarkhwastButton(
        label: l10n.next,
        onPressed: () =>
            fixing ? context.pop() : context.push('/apply/$workflowId/check'),
      ),
      children: [
        Text(
          ltrNumbers(l10n.docsReady(done, required.length)),
          style: text.labelLarge,
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: required.isEmpty ? 1 : done / required.length,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.border,
          ),
        ),
        Text(
          l10n.docsIntro,
          style: text.bodyLarge!.copyWith(color: AppColors.muted),
        ),
        for (final doc in docs)
          _DocTile(
            doc: doc,
            ticked: draft.ticks.contains(doc.key),
            onChanged: (ticked) => ref
                .read(draftProvider(workflowId).notifier)
                .tick(doc.key, ticked),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Icon(LucideIcons.info, size: 18, color: AppColors.muted),
            Expanded(
              child: Text(
                ltrNumbers(source),
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DocTile extends ConsumerWidget {
  const _DocTile({
    required this.doc,
    required this.ticked,
    required this.onChanged,
  });

  final DocItem doc;
  final bool ticked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = ref.watch(languageProvider);
    final (level, levelColor) = switch (doc.level) {
      'required' => (l10n.levelRequired, AppColors.primary),
      'conditional' => (l10n.levelConditional, AppColors.attention),
      _ => (l10n.levelHelpful, AppColors.muted),
    };
    final copy = switch (doc.copy) {
      'original' => l10n.copyOriginal,
      'print' => l10n.copyPrint,
      _ => l10n.copyPhotocopy,
    };
    final name = pick(doc.label, language);

    return Semantics(
      checked: ticked,
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: ticked ? AppColors.primary : AppColors.border,
            width: ticked ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!ticked),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ticked ? AppColors.primary : AppColors.card,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: ticked ? AppColors.primary : AppColors.muted,
                      width: 2,
                    ),
                  ),
                  child: ticked
                      ? const Icon(
                          LucideIcons.check,
                          size: 18,
                          color: AppColors.card,
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(name, style: text.titleMedium),
                      Text(
                        pick(doc.reason, language),
                        style: text.bodySmall!.copyWith(color: AppColors.muted),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Tag(level, color: levelColor),
                          Tag(copy, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
                SpeakerButton(
                  text: name,
                  onPressed: () => readAloudText(ref, doc.label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
