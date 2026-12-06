import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/database.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/error_card.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

// 10 Check Report: errors first, and the PDF button stays locked until
// every error is fixed.
class CheckScreen extends ConsumerStatefulWidget {
  const CheckScreen({super.key, required this.workflowId});

  final String workflowId;

  @override
  ConsumerState<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends ConsumerState<CheckScreen> {
  bool _showPassed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final workflow = ref.watch(workflowProvider(widget.workflowId)).value;
    final draft = ref.watch(draftProvider(widget.workflowId)).value;
    final profile = ref.watch(profileProvider);
    if (workflow == null || draft == null || !profile.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;

    CheckResult run(AppLocalizations t, Locale language) => checkApplication(
      workflow: workflow,
      draft: draft,
      profile: profile.value,
      t: t,
      language: language,
      now: DateTime.now(),
    );
    final result = run(l10n, language);
    final problems = result.problems;
    final ok = problems.isEmpty;

    // the voice reads Urdu or English, so the report is also made in that language
    void speak(int index) {
      final isEnglish = language == english;
      final spoken = isEnglish ? english : urdu;
      final problem = run(
        lookupAppLocalizations(spoken),
        spoken,
      ).problems[index];
      ref
          .read(speakerProvider)
          .speak('${problem.title}۔ ${problem.example}', english: isEnglish);
    }

    return AppPage(
      title: l10n.checkTitle,
      trailing: SpeakerButton(
        text: l10n.checkTitle,
        onPressed: () => readAloud(
          ref,
          (t) => ok
              ? '${t.allGood}۔ ${t.allGoodHint}'
              : '${t.toFix(problems.length)}۔ ${t.fixBeforePdf}',
        ),
      ),
      bottom: DarkhwastButton(
        label: l10n.makePdf,
        onPressed: ok
            ? () => context.push('/apply/${widget.workflowId}/preview')
            : null,
      ),
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: ok ? AppColors.primaryTint : AppColors.attentionTint,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  ok ? LucideIcons.circleCheckBig : LucideIcons.triangleAlert,
                  color: ok ? AppColors.primary : AppColors.attention,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ltrNumbers(
                          ok ? l10n.allGood : l10n.toFix(problems.length),
                        ),
                        style: text.titleMedium!.copyWith(
                          color: ok ? AppColors.primary : AppColors.attention,
                        ),
                      ),
                      Text(
                        ok ? l10n.allGoodHint : l10n.fixBeforePdf,
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (var i = 0; i < problems.length; i++)
          ErrorCard(
            title: problems[i].title,
            userValue: problems[i].value,
            correctExample: problems[i].example,
            onFix: () => context.push(problems[i].fixPath),
            onSpeak: () => speak(i),
          ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => _showPassed = !_showPassed),
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      const Icon(LucideIcons.check, color: AppColors.primary),
                      Expanded(
                        child: Text(
                          ltrNumbers(l10n.passedCount(result.passed.length)),
                          style: text.titleMedium,
                        ),
                      ),
                      Text(
                        _showPassed ? l10n.hide : l10n.show,
                        style: text.labelLarge!.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      Icon(
                        _showPassed
                            ? LucideIcons.chevronUp
                            : LucideIcons.chevronDown,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showPassed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      for (final name in result.passed)
                        Text('✓  $name', style: text.bodyLarge),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            const Icon(LucideIcons.file, size: 20, color: AppColors.muted),
            Expanded(
              child: Text(
                l10n.signNote,
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
