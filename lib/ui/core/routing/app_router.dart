import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/approvals/views/approvals_screen.dart';
import '../../features/assistant/views/assistant_screen.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../../features/auth/views/login_screen.dart';
import '../../features/auth/views/register_screen.dart';
import '../../features/budgets/views/budgets_screen.dart';
import '../../features/dashboard/views/dashboard_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/transactions/views/transactions_screen.dart';
import '../../features/welcome/welcome_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/app_shell.dart';

GoRouter createAppRouter(AuthViewModel authVm) {
  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: authVm,
    redirect: (context, state) {
      final location = state.matchedLocation;

      if (authVm.isInitializing) {
        return null;
      }

      final isPublicRoute =
          location == '/welcome' ||
          location == '/masuk' ||
          location == '/daftar';

      if (!authVm.isAuthenticated) {
        return isPublicRoute ? null : '/welcome';
      }

      if (!authVm.onboardingCompleted) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (isPublicRoute || location == '/onboarding') {
        return '/dashboard';
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(path: '/masuk', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/daftar',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/transactions',
                builder: (context, state) => TransactionsScreen(
                  autoOpenAdd: state.uri.queryParameters['tambah'] == '1',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/assistant',
                builder: (context, state) => AssistantScreen(
                  revisionActionId: state.uri.queryParameters['revisi'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/approvals',
                builder: (context, state) => const ApprovalsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(child: Text('Halaman tidak ditemukan: ${state.uri}')),
    ),
  );
}
