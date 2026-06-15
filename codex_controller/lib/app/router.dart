import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_state.dart';
import '../features/auth/login_screen.dart';
import '../features/new_task/new_task_screen.dart';
import '../features/review/code_review_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/task_detail/task_detail_screen.dart';
import '../features/task_list/task_list_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/tasks',
    redirect: (context, state) {
      final isLoading = authAsync.isLoading;
      if (isLoading) return null;

      final authValue = authAsync.valueOrNull;
      final isAuthenticated = authValue is AuthAuthenticated;
      final isLoginPage = state.matchedLocation == '/login';

      if (!isAuthenticated && !isLoginPage) return '/login';
      if (isAuthenticated && isLoginPage) return '/tasks';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/tasks',
        builder: (context, state) => const TaskListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const NewTaskScreen(),
          ),
          GoRoute(
            path: ':taskId',
            builder: (context, state) =>
                TaskDetailScreen(taskId: state.pathParameters['taskId']!),
            routes: [
              GoRoute(
                path: 'review',
                builder: (context, state) =>
                    CodeReviewScreen(taskId: state.pathParameters['taskId']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
