import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_scaffold.dart';
import '../domain/entities/project.dart';
import '../domain/entities/task_item.dart';
import '../features/auth/pages/login_page.dart';
import '../features/projects/pages/create_edit_project_page.dart';
import '../features/projects/pages/projects_page.dart';
import '../features/reports/pages/project_report_page.dart';
import '../features/reports/pages/reports_hub_page.dart';
import '../features/settings/pages/settings_page.dart';
import '../features/splash/pages/splash_page.dart';
import '../features/tasks/pages/create_edit_task_page.dart';
import '../features/tasks/pages/my_tasks_page.dart';
import '../features/tasks/pages/project_tasks_page.dart';
import '../features/tasks/pages/task_details_page.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Central [GoRouter] configuration. The bottom-nav destinations
/// (Projects, My Tasks, Reports, Settings) are wired as
/// [StatefulShellRoute] branches so each keeps its own navigation stack,
/// while modal-style screens (create/edit forms, task details) are pushed
/// on top using the root navigator.
GoRouter buildRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (BuildContext context, GoRouterState state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) => const LoginPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
          return AppScaffold(navigationShell: shell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/projects',
                builder: (BuildContext context, GoRouterState state) => const ProjectsPage(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'create',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext context, GoRouterState state) =>
                        const CreateEditProjectPage(),
                  ),
                  GoRoute(
                    path: ':projectId/edit',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext context, GoRouterState state) {
                      final Project? project = state.extra as Project?;
                      return CreateEditProjectPage(existingProject: project);
                    },
                  ),
                  GoRoute(
                    path: ':projectId/tasks',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext context, GoRouterState state) {
                      final String projectId = state.pathParameters['projectId']!;
                      return ProjectTasksPage(projectId: projectId);
                    },
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'create',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (BuildContext context, GoRouterState state) {
                          final String projectId = state.pathParameters['projectId']!;
                          return CreateEditTaskPage(projectId: projectId);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':projectId/report',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext context, GoRouterState state) {
                      final String projectId = state.pathParameters['projectId']!;
                      return ProjectReportPage(projectId: projectId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/my-tasks',
                builder: (BuildContext context, GoRouterState state) => const MyTasksPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/reports',
                builder: (BuildContext context, GoRouterState state) => const ReportsHubPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                builder: (BuildContext context, GoRouterState state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/tasks/:taskId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String taskId = state.pathParameters['taskId']!;
          return TaskDetailsPage(taskId: taskId);
        },
        routes: <RouteBase>[
          GoRoute(
            path: 'edit',
            parentNavigatorKey: rootNavigatorKey,
            builder: (BuildContext context, GoRouterState state) {
              final String taskId = state.pathParameters['taskId']!;
              final TaskItem? task = state.extra as TaskItem?;
              // projectId is recovered from the task itself so this route
              // works from a deep link even without prior navigation.
              return CreateEditTaskPage(
                projectId: task?.projectId ?? '',
                existingTask: task,
              );
            },
          ),
        ],
      ),
    ],
  );
}
