import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../data/local/hive_service.dart';
import '../data/repositories/hive_project_repository.dart';
import '../data/repositories/hive_staff_repository.dart';
import '../data/repositories/hive_task_repository.dart';
import '../data/repositories/local_report_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../domain/repositories/report_repository.dart';
import '../domain/repositories/staff_repository.dart';
import '../domain/repositories/task_repository.dart';
import '../features/projects/bloc/project_bloc.dart';
import '../features/reports/bloc/report_bloc.dart';
import '../features/settings/cubit/current_user_cubit.dart';
import '../features/tasks/bloc/task_bloc.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cubit.dart';

/// Root widget: wires the concrete Hive repositories behind their domain
/// interfaces via [RepositoryProvider], then exposes the app-wide BLoCs and
/// cubits via [MultiBlocProvider], and finally builds the [MaterialApp]
/// with [GoRouter] and both light/dark [ThemeData].
class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    final HiveService hiveService = HiveService.instance;
    // Built once per `TaskFlowApp` build (not per theme change) so
    // navigation state survives theme toggles — the inner `Builder` below
    // rebuilds independently when `ThemeCubit` emits.
    final GoRouter router = buildRouter();

    return MultiRepositoryProvider(
      providers: <RepositoryProvider<Object>>[
        RepositoryProvider<ProjectRepository>(
          create: (_) => HiveProjectRepository(hiveService),
        ),
        RepositoryProvider<TaskRepository>(
          create: (_) => HiveTaskRepository(hiveService),
        ),
        RepositoryProvider<ReportRepository>(
          create: (_) => LocalReportRepository(hiveService),
        ),
        RepositoryProvider<StaffRepository>(
          create: (_) => HiveStaffRepository(hiveService),
        ),
      ],
      child: MultiBlocProvider(
        providers: <BlocProvider<StateStreamableSource<Object?>>>[
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(hiveService)),
          BlocProvider<CurrentUserCubit>(
            create: (BuildContext context) => CurrentUserCubit(
              hiveService,
              context.read<StaffRepository>(),
            ),
          ),
          BlocProvider<ProjectBloc>(
            create: (BuildContext context) => ProjectBloc(context.read<ProjectRepository>()),
          ),
          BlocProvider<TaskBloc>(
            create: (BuildContext context) => TaskBloc(context.read<TaskRepository>()),
          ),
          BlocProvider<ReportBloc>(
            create: (BuildContext context) => ReportBloc(context.read<ReportRepository>()),
          ),
        ],
        child: Builder(
          builder: (BuildContext context) {
            final ThemeMode themeMode = context.watch<ThemeCubit>().state;
            return MaterialApp.router(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
              routerConfig: router,
            );
          },
        ),
      ),
    );
  }
}
