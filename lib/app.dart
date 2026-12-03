import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'language.dart';
import 'theme.dart';

class DarkhwastApp extends ConsumerWidget {
  const DarkhwastApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final isUrdu = language == urdu;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: buildTheme(urduScript: isUrdu),
      locale: language,
      supportedLocales: AppLocalizations.supportedLocales,
      // the list inside AppLocalizations still uses Flutter's old Material package
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // Flutter treats every "ur" locale as right to left, even Roman Urdu
      builder: (context, child) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
    );
  }
}
