import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../widgets/text.dart';

import '../data/auth.dart';
import '../features/add/add_document_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/mfa_screens.dart';
import '../features/auth/password_screens.dart';
import '../features/auth/register_screen.dart';
import '../data/models.dart';
import '../features/documents/confirm_date_screen.dart';
import '../features/documents/documents_screen.dart';
import '../features/family/family_screen.dart';
import '../features/activity/activity_screen.dart';
import '../features/home/costs_screen.dart';
import '../features/privacy/permissions_screen.dart';
import '../features/plan/form_pack_screen.dart';
import '../features/trip/trip_screens.dart';
import '../features/weather/weather_widgets.dart';
import '../features/ask/ask_screen.dart';
import '../features/home/home_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/privacy/privacy_screen.dart';
import '../widgets/guide.dart';
import 'theme.dart';
import 'l10n.dart';

/// Screens a signed-out user may open.
const _publicPaths = {'/login', '/register', '/forgot-password'};

/// Signed-out users only see the public screens; signing in or out moves them automatically.
/// With an authenticator app set up, a password sign-in is held on /mfa until the code is
/// entered (D-044). Opening a password-reset link signs the user in but holds them on
/// /reset-password until they choose a new password (after the code, if they have one).
String? authRedirect(AuthService auth, String location) {
  if (auth.isSignedIn && auth.needsMfaCode) {
    return location == '/mfa' ? null : '/mfa';
  }
  if (location == '/mfa') return auth.isSignedIn ? '/' : '/login';
  if (auth.isRecoveringPassword) {
    return location == '/reset-password' ? null : '/reset-password';
  }
  final public = _publicPaths.contains(location);
  if (!auth.isSignedIn) return public ? null : '/login';
  if (public || location == '/reset-password') return '/';
  return null;
}

GoRouter buildRouter(AuthService auth) => GoRouter(
  initialLocation: '/',
  refreshListenable: auth,
  redirect: (context, state) => authRedirect(auth, state.matchedLocation),
  routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    GoRoute(
      path: '/forgot-password',
      builder: (_, _) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/reset-password',
      builder: (_, _) => const ResetPasswordScreen(),
    ),
    GoRoute(path: '/mfa', builder: (_, _) => const MfaCodeScreen()),
    GoRoute(path: '/account/mfa', builder: (_, _) => const MfaSettingsScreen()),
    GoRoute(
      path: '/account/password',
      builder: (_, _) => const ChangePasswordScreen(),
    ),
    GoRoute(path: '/add', builder: (_, _) => const AddDocumentScreen()),
    GoRoute(
      path: '/add/details',
      builder: (_, state) {
        final extra = state.extra as ({String personId, String note})?;
        if (extra == null) return const AddDocumentScreen();
        return DocumentDetailsScreen(
          personId: extra.personId,
          note: extra.note,
        );
      },
    ),
    GoRoute(path: '/plan', builder: (_, _) => const PlanScreen()),
    GoRoute(path: '/ask', builder: (_, _) => const AskScreen()),
    GoRoute(path: '/activity', builder: (_, _) => const ActivityScreen()),
    GoRoute(path: '/costs', builder: (_, _) => const CostsScreen()),
    GoRoute(path: '/permissions', builder: (_, _) => const PermissionsScreen()),
    GoRoute(path: '/trip', builder: (_, _) => const TripsScreen()),
    GoRoute(path: '/trip/new', builder: (_, _) => const NewTripScreen()),
    GoRoute(
      path: '/trip/:id',
      builder: (_, state) => TripPlanScreen(
        tripId: state.pathParameters['id']!,
        initial: state.extra as TripPlan?,
      ),
    ),
    GoRoute(
      path: '/weather',
      builder: (_, state) =>
          WeatherScreen(initial: state.extra as WeatherReport?),
    ),
    GoRoute(
      path: '/form-pack/:id',
      builder: (_, state) => FormPackScreen(
        documentId: state.pathParameters['id']!,
        title: state.extra as String?,
      ),
    ),
    GoRoute(
      path: '/documents/confirm',
      builder: (_, state) {
        final extra = state.extra as ({Document document, String? person})?;
        if (extra == null) return const DocumentsScreen();
        return ConfirmDateScreen(
          document: extra.document,
          personName: extra.person,
        );
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _TabShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/documents',
              builder: (_, _) => const DocumentsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/family', builder: (_, _) => const FamilyScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/privacy', builder: (_, _) => const PrivacyScreen()),
          ],
        ),
      ],
    ),
  ],
);

class _TabShell extends StatelessWidget {
  const _TabShell({required this.shell});
  final StatefulNavigationShell shell;

  static const _titles = ['Daftar', 'Documents', 'Family', 'Privacy and data'];

  /// The bar has five slots, as in the design: the middle one is the raised + button.
  static const _gap = 2;
  int get _barIndex =>
      shell.currentIndex >= _gap ? shell.currentIndex + 1 : shell.currentIndex;

  @override
  Widget build(BuildContext context) {
    // The tab labels are plain strings: rebuild them when the language changes.
    Localizations.maybeLocaleOf(context);
    return Scaffold(
      appBar: AppBar(
        title: shell.currentIndex == 0
            ? const BrandTitle()
            : Text(_titles[shell.currentIndex]),
        actions: [
          if (shell.currentIndex == 0)
            IconButton(
              key: const Key('open-guide'),
              tooltip: tr('How Daftar works'),
              icon: const Icon(Icons.help_outline),
              onPressed: () => showGuide(context),
            ),
        ],
      ),
      body: shell,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 18),
        child: FloatingActionButton(
          tooltip: tr('Add a document'),
          onPressed: () => context.push('/add'),
          child: const Icon(Icons.add, size: 28),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: NavigationBar(
          selectedIndex: _barIndex,
          onDestinationSelected: (i) {
            if (i == _gap) return;
            final branch = i > _gap ? i - 1 : i;
            shell.goBranch(
              branch,
              initialLocation: branch == shell.currentIndex,
            );
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: tr('Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.description_outlined),
              selectedIcon: const Icon(Icons.description),
              label: tr('Documents'),
            ),
            // Room for the + button.
            const NavigationDestination(
              enabled: false,
              icon: SizedBox.shrink(),
              label: '',
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline),
              selectedIcon: const Icon(Icons.people),
              label: tr('Family'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.shield_outlined),
              selectedIcon: const Icon(Icons.shield),
              label: tr('Privacy'),
            ),
          ],
        ),
      ),
    );
  }
}
