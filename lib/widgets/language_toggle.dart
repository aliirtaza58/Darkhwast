import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../language.dart';
import '../theme.dart';

// Small switch in the home header to change the app language.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(languageProvider);

    Widget segment(Locale language, String name, String spoken) {
      final chosen = selected == language;
      return Semantics(
        selected: chosen,
        button: true,
        label: spoken,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => ref.read(languageProvider.notifier).set(language),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: chosen ? AppColors.primary : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              name,
              style: TextStyle(
                fontFamily: language == urdu ? nastaliq : inter,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: language == urdu ? 1.6 : 1.2,
                color: chosen ? AppColors.card : AppColors.ink,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      // the order stays the same in every language
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            segment(urdu, 'اردو', 'Urdu'),
            segment(romanUrdu, 'Roman', 'Roman Urdu'),
            segment(english, 'EN', 'English'),
          ],
        ),
      ),
    );
  }
}
