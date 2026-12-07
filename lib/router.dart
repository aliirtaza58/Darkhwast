import 'package:go_router/go_router.dart';

import 'screens/check_screen.dart';
import 'screens/choose_screen.dart';
import 'screens/docs_screen.dart';
import 'screens/home_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/question_screen.dart';
import 'screens/voice_screen.dart';
import 'screens/welcome_screen.dart';

GoRoute _page(String path, String name, {String? next}) {
  return GoRoute(
    path: path,
    builder: (context, state) => PlaceholderScreen(name: name, next: next),
  );
}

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
  const wf = '/apply/lesco_wrong_bill';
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
              _page('/records', '13 My Applications', next: '/records/1'),
            ],
          ),
          StatefulShellBranch(
            routes: [_page('/settings', '16 Settings', next: '/settings/help')],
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
      _page('/apply/:wf/submit', '12 Where to Submit', next: '$wf/saved'),
      _page('/apply/:wf/saved', '20 Complaint Saved', next: '/records'),
      _page('/records/:id', '14 Application Detail and Follow-up'),
      _page('/scan', '15 Scan Form and Explain'),
      _page('/settings/help', '17 Help and Privacy'),
    ],
  );
}
