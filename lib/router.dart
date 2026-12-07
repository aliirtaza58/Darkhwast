import 'package:go_router/go_router.dart';

import 'screens/check_screen.dart';
import 'screens/choose_screen.dart';
import 'screens/docs_screen.dart';
import 'screens/help_screen.dart';
import 'screens/home_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/question_screen.dart';
import 'screens/record_screen.dart';
import 'screens/records_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/submit_screen.dart';
import 'screens/voice_screen.dart';
import 'screens/welcome_screen.dart';

String firstPage({
  required bool languageChosen,
  required bool signedIn,
  required bool hasProfile,
}) {
  if (!languageChosen) return '/welcome';
  if (!signedIn) return '/login';
  if (!hasProfile) return '/profile/setup';
  return '/home';
}

// 18 routes for 20 screens: 18 is the empty state of /records and
// 19 is the error state of the voice and scan screens.
GoRouter createRouter({String initialLocation = '/welcome'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/login/otp', builder: (_, _) => const OtpScreen()),
      GoRoute(path: '/profile/setup', builder: (_, _) => const ProfileScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                builder: (_, _) => const RecordsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/apply', builder: (_, _) => const ChooseScreen()),
      GoRoute(
        path: '/apply/:wf/q/:n',
        builder: (_, state) => QuestionScreen(
          workflowId: state.pathParameters['wf']!,
          number: int.tryParse(state.pathParameters['n']!) ?? 1,
          fixing: state.uri.queryParameters['fix'] == '1',
        ),
      ),
      GoRoute(
        path: '/apply/:wf/q/:n/voice',
        builder: (_, state) => VoiceScreen(
          workflowId: state.pathParameters['wf']!,
          number: int.tryParse(state.pathParameters['n']!) ?? 1,
        ),
      ),
      GoRoute(
        path: '/apply/:wf/docs',
        builder: (_, state) => DocsScreen(
          workflowId: state.pathParameters['wf']!,
          fixing: state.uri.queryParameters['fix'] == '1',
        ),
      ),
      GoRoute(
        path: '/apply/:wf/check',
        builder: (_, state) =>
            CheckScreen(workflowId: state.pathParameters['wf']!),
      ),
      GoRoute(
        path: '/apply/:wf/preview',
        builder: (_, state) =>
            PreviewScreen(workflowId: state.pathParameters['wf']!),
      ),
      GoRoute(
        path: '/apply/:wf/submit',
        builder: (_, state) =>
            SubmitScreen(workflowId: state.pathParameters['wf']!),
      ),
      GoRoute(
        path: '/apply/:wf/saved',
        builder: (_, state) => SavedScreen(
          id: int.tryParse(state.uri.queryParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/records/:id',
        builder: (_, state) =>
            RecordScreen(id: int.tryParse(state.pathParameters['id']!) ?? 0),
      ),
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
      GoRoute(path: '/settings/help', builder: (_, _) => const HelpScreen()),
    ],
  );
}
