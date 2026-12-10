import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/db/providers.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/insights/insights_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/about_screen.dart';
import 'features/settings/categories_screen.dart';
import 'features/settings/info_screen.dart';
import 'features/settings/lock_settings_screen.dart';
import 'features/settings/profile_cycle_screen.dart';
import 'features/settings/reminders_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/home_shell.dart';
import 'features/today/today_screen.dart';
import 'l10n/app_localizations.dart';

const _splash = '/splash';
const _error = '/error';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(settingsProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: _splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final async = ref.read(settingsProvider);
      if (async.hasError && !async.hasValue) {
        return loc == _error ? null : _error;
      }
      final settings = async.value;
      if (settings == null) return loc == _splash ? null : _splash;
      if (!settings.onboardingDone) {
        return loc == '/onboarding' ? null : '/onboarding';
      }
      if (loc == '/onboarding' || loc == _splash) return '/today';
      return null;
    },
    routes: [
      GoRoute(
        path: _splash,
        builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
      ),
      GoRoute(
        path: _error,
        builder: (c, _) => Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppLocalizations.of(c)!.errLoad,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (_, _) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (_, _) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (_, _) => const ProfileCycleScreen(),
                  ),
                  GoRoute(
                    path: 'categories',
                    builder: (_, _) => const CategoriesScreen(),
                  ),
                  GoRoute(
                    path: 'reminders',
                    builder: (_, _) => const RemindersScreen(),
                  ),
                  GoRoute(
                    path: 'lock',
                    builder: (_, _) => const LockSettingsScreen(),
                  ),
                  GoRoute(path: 'info', builder: (_, _) => const InfoScreen()),
                  GoRoute(
                    path: 'about',
                    builder: (_, _) => const AboutScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
