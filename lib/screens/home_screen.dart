import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/language_toggle.dart';
import '../widgets/option_card.dart';
import '../widgets/speaker_button.dart';

const lescoWorkflow = 'lesco_wrong_bill';

// 05 Home
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final hasDraft = ref.watch(hasDraftProvider(lescoWorkflow)).value ?? false;
    final step = ref.watch(draftProvider(lescoWorkflow)).value?.step ?? 1;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Darkhwast',
                        style: text.headlineMedium!.copyWith(
                          fontFamily: inter,
                          height: 1.3,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'درخواست',
                        style: text.titleLarge!.copyWith(
                          fontFamily: nastaliq,
                          fontWeight: FontWeight.w400,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const LanguageToggle(),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.homeQuestion, style: text.titleLarge),
                          Text(
                            l10n.homeHint,
                            style: text.bodyLarge!.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SpeakerButton(
                      text: l10n.homeQuestion,
                      onPressed: () => readAloud(
                        ref,
                        (t) => '${t.homeQuestion}۔ ${t.homeHint}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (hasDraft) ...[
                  OptionCard(
                    icon: LucideIcons.fileClock,
                    title: l10n.unfinished,
                    subtitle: l10n.unfinishedHint,
                    highlighted: true,
                    onTap: () => context.push('/apply/$lescoWorkflow/q/$step'),
                    onSpeak: () => readAloud(
                      ref,
                      (t) => '${t.unfinished}۔ ${t.unfinishedHint}',
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => ref
                          .read(draftProvider(lescoWorkflow).notifier)
                          .clear(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.attention,
                        minimumSize: const Size(44, 44),
                        textStyle: text.labelLarge,
                      ),
                      child: Text(l10n.startOver),
                    ),
                  ),
                ],
                OptionCard(
                  icon: LucideIcons.pen,
                  title: l10n.newApplication,
                  subtitle: l10n.newApplicationHint,
                  highlighted: !hasDraft,
                  onTap: () => context.push('/apply'),
                  onSpeak: () => readAloud(
                    ref,
                    (t) => '${t.newApplication}۔ ${t.newApplicationHint}',
                  ),
                ),
                const SizedBox(height: 12),
                OptionCard(
                  icon: LucideIcons.camera,
                  title: l10n.scanPhoto,
                  subtitle: l10n.scanPhotoHint,
                  onTap: () => context.push('/scan'),
                  onSpeak: () => readAloud(
                    ref,
                    (t) => '${t.scanPhoto}۔ ${t.scanPhotoHint}',
                  ),
                ),
                const SizedBox(height: 12),
                OptionCard(
                  icon: LucideIcons.folder,
                  title: l10n.myApplications,
                  subtitle: l10n.myApplicationsHint,
                  onTap: () => context.go('/records'),
                  onSpeak: () => readAloud(
                    ref,
                    (t) => '${t.myApplications}۔ ${t.myApplicationsHint}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
