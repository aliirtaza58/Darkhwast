import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/database.dart';
import 'language.dart';
import 'router.dart';
import 'screens/startup_error_screen.dart';
import 'services/auth_service.dart';
import 'validators.dart';

// Sends only the error type and the code location. Error messages can
// contain what the user typed, so they are left out.
void _report(Object error, StackTrace? stack) {
  FirebaseCrashlytics.instance.recordError(
    error.runtimeType.toString(),
    stack,
    fatal: true,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await _start();
  } catch (error, stack) {
    // never delete the data here, the problem may go away on the next try
    if (kReleaseMode && Firebase.apps.isNotEmpty) _report(error, stack);
    runApp(StartupErrorApp(onRetry: main));
  }
}

Future<void> _start() async {
  await Firebase.initializeApp();
  // reading a form with Gemini needs App Check. Debug builds print a token
  // to logcat that must be added in the Firebase console.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
  );
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
    kReleaseMode,
  );
  if (kReleaseMode) {
    FlutterError.onError = (details) =>
        _report(details.exception, details.stack);
    PlatformDispatcher.instance.onError = (error, stack) {
      _report(error, stack);
      return true;
    };
  }

  final database = await openAppDatabase();
  final language = localeFromSetting(await database.setting('language'));
  final auth = AuthService();
  // after a restart the number comes from the signed-in account
  auth.phone =
      formatMobile(FirebaseAuth.instance.currentUser?.phoneNumber ?? '') ?? '';
  final hasProfile = await database.profile() != null;

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        authProvider.overrideWithValue(auth),
        if (language != null) startLanguageProvider.overrideWithValue(language),
      ],
      child: DarkhwastApp(
        router: createRouter(
          initialLocation: firstPage(
            languageChosen: language != null,
            signedIn: auth.signedIn,
            hasProfile: hasProfile,
          ),
        ),
      ),
    ),
  );
}
