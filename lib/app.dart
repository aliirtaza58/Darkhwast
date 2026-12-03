import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'l10n/app_localizations.dart';
import 'theme.dart';

const english = Locale('en');
const urdu = Locale('ur');
const romanUrdu = Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn');

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => romanUrdu;

  void set(Locale locale) => state = locale;
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class DarkhwastApp extends ConsumerWidget {
  const DarkhwastApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final isUrdu = locale == urdu;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: buildTheme(urduScript: isUrdu),
      locale: locale,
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
