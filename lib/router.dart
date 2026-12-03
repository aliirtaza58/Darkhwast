import 'package:go_router/go_router.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/profile_screen.dart';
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
            routes: [_page('/home', '05 Home', next: '/apply')],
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
      _page('/apply', '06 Choose Application', next: '$wf/q/1'),
      _page('/apply/:wf/q/:n', '07 Guided Question', next: '$wf/q/1/voice'),
      _page('/apply/:wf/q/:n/voice', '08 Voice Input', next: '$wf/docs'),
      _page('/apply/:wf/docs', '09 Documents Checklist', next: '$wf/check'),
      _page('/apply/:wf/check', '10 Check Report', next: '$wf/preview'),
      _page('/apply/:wf/preview', '11 Preview and Edit', next: '$wf/submit'),
      _page('/apply/:wf/submit', '12 Where to Submit', next: '$wf/saved'),
      _page('/apply/:wf/saved', '20 Complaint Saved', next: '/records'),
      _page('/records/:id', '14 Application Detail and Follow-up'),
      _page('/scan', '15 Scan Form and Explain'),
      _page('/settings/help', '17 Help and Privacy'),
    ],
  );
}
