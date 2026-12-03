import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../language.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';

// 01 Welcome and Language
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final selected = ref.watch(languageProvider);
    final muted = text.bodyLarge!.copyWith(color: AppColors.muted);

    // each language is written in its own letters, so anyone can find theirs
    Widget option(Locale language, String name, String hint) {
      final chosen = selected == language;
      return Semantics(
        selected: chosen,
        button: true,
        child: Material(
          color: chosen ? AppColors.primaryTint : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(
              color: chosen ? AppColors.primary : AppColors.border,
              width: chosen ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => ref.read(languageProvider.notifier).set(language),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: text.titleLarge!.copyWith(
                            fontFamily: language == urdu ? nastaliq : inter,
                            height: language == urdu ? 2 : 1.4,
                          ),
                        ),
                        Text(
                          hint,
                          style: text.bodySmall!.copyWith(
                            fontFamily: inter,
                            height: 1.4,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    chosen ? LucideIcons.circleCheckBig : LucideIcons.circle,
                    color: chosen ? AppColors.primary : AppColors.muted,
                    size: 28,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return AppPage(
      bottom: DarkhwastButton(
        label: l10n.next,
        onPressed: () async {
          // also saves the language when the user keeps the first choice
          await ref.read(languageProvider.notifier).set(selected);
          if (context.mounted) context.push('/login');
        },
      ),
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(LucideIcons.pen, size: 40, color: AppColors.card),
          ),
        ),
        Text(
          l10n.appName,
          textAlign: TextAlign.center,
          style: text.headlineMedium!.copyWith(
            fontSize: 30,
            color: AppColors.primary,
          ),
        ),
        Text(l10n.tagline, textAlign: TextAlign.center, style: muted),
        Text(
          l10n.notGovernment,
          textAlign: TextAlign.center,
          style: text.bodySmall!.copyWith(color: AppColors.muted),
        ),
        Row(
          children: [
            Expanded(child: Text(l10n.chooseLanguage, style: text.titleLarge)),
            SpeakerButton(
              text: l10n.chooseLanguage,
              onPressed: () => readAloud(ref, (t) => t.chooseLanguage),
            ),
          ],
        ),
        option(urdu, 'اردو', 'Urdu rasm-ul-khat'),
        option(romanUrdu, 'Roman Urdu', 'Angrezi huroof mein Urdu'),
        option(english, 'English', 'App in English'),
        Text(
          l10n.changeLater,
          textAlign: TextAlign.center,
          style: text.bodySmall!.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}
