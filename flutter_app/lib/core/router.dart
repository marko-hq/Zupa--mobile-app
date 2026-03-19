import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/verify_email_screen.dart';
import '../screens/auth/trial_pending_screen.dart';
import '../screens/auth/trial_rejected_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/shell/shell_screen.dart';
import '../screens/generate/generate_screen.dart';
import '../screens/generate/result_screen.dart';
import '../screens/posts/posts_screen.dart';
import '../screens/posts/post_detail_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/profile_screen.dart';
import '../screens/settings/workspaces_screen.dart';
import '../screens/settings/workspace_detail_screen.dart';
import '../screens/settings/subscription_screen.dart';
import '../screens/settings/prompts_screen.dart';
import '../screens/settings/connections_screen.dart';
import '../screens/settings/preferences_screen.dart';
import '../screens/settings/personas_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Bridges Riverpod auth state changes → GoRouter's refreshListenable so the
/// GoRouter instance itself is stable (never recreated), only its redirect
/// logic re-runs when auth state changes.
class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(Ref ref) {
    ref.listen<AuthState>(authStateProvider, (_, __) {
      notifyListeners();
    });
  }
}

final _authRouterNotifierProvider = Provider<_AuthRouterNotifier>(
  (ref) => _AuthRouterNotifier(ref),
);

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(_authRouterNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/generate',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final isAuthenticated = authState.token != null;
      final isLoading = authState.isLoading;
      final location = state.uri.path;

      // While loading, show login (prevents shell from flashing)
      if (isLoading) {
        final isAuthRoute = location.startsWith('/auth');
        return isAuthRoute ? null : '/auth/login';
      }

      final isAuthRoute = location.startsWith('/auth');

      if (!isAuthenticated && !isAuthRoute) {
        return '/auth/login';
      }

      if (isAuthenticated && isAuthRoute) {
        final trialStatus = authState.user?.trialStatus;
        if (trialStatus == 'pending_review') {
          return location == '/auth/trial-pending' ? null : '/auth/trial-pending';
        }
        if (trialStatus == 'rejected') {
          return location == '/auth/trial-rejected' ? null : '/auth/trial-rejected';
        }
        return '/generate';
      }

      if (isAuthenticated && !isAuthRoute) {
        final trialStatus = authState.user?.trialStatus;
        if (trialStatus == 'pending_review') {
          return '/auth/trial-pending';
        }
        if (trialStatus == 'rejected') {
          return '/auth/trial-rejected';
        }
      }

      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/verify-email',
        builder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return VerifyEmailScreen(token: token);
        },
      ),
      GoRoute(
        path: '/auth/trial-pending',
        builder: (context, state) => const TrialPendingScreen(),
      ),
      GoRoute(
        path: '/auth/trial-rejected',
        builder: (context, state) => const TrialRejectedScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Shell with bottom navigation
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => ShellScreen(
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorKey,
            routes: [
              GoRoute(
                path: '/generate',
                builder: (context, state) => const GenerateScreen(),
                routes: [
                  GoRoute(
                    path: 'result',
                    builder: (context, state) => const ResultScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/posts',
                builder: (context, state) => const PostsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => PostDetailScreen(
                      postId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ProfileScreen(),
                  ),
                  GoRoute(
                    path: 'workspaces',
                    builder: (context, state) => const WorkspacesScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => WorkspaceDetailScreen(
                          workspaceId: state.pathParameters['id']!,
                        ),
                        routes: [
                          GoRoute(
                            path: 'personas',
                            builder: (context, state) => PersonasScreen(
                              workspaceId: state.pathParameters['id']!,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'subscription',
                    builder: (context, state) => const SubscriptionScreen(),
                  ),
                  GoRoute(
                    path: 'prompts',
                    builder: (context, state) => const PromptsScreen(),
                  ),
                  GoRoute(
                    path: 'connections',
                    builder: (context, state) => const ConnectionsScreen(),
                  ),
                  GoRoute(
                    path: 'preferences',
                    builder: (context, state) => const PreferencesScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.path}'),
      ),
    ),
  );
});
