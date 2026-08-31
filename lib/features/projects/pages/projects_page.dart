import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../settings/cubit/current_user_cubit.dart';
import '../bloc/project_bloc.dart';
import '../widgets/project_card.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ProjectBloc>().add(const ProjectsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<CurrentUserCubit>().state;
    final greetingName = currentUser?.name.split(' ').first ?? 'there';

    return Scaffold(
      appBar: AppBar(
        title: Text('Good morning, $greetingName'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh projects',
            onPressed: () => context.read<ProjectBloc>().add(const ProjectsRefreshed()),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      floatingActionButton: currentUser?.isAdmin == true
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/projects/create'),
              icon: const Icon(Icons.add),
              label: const Text('New Project'),
            )
          : null,
      body: BlocBuilder<ProjectBloc, ProjectState>(
        builder: (BuildContext context, ProjectState state) {
          if (state is ProjectLoading || state is ProjectInitial) {
            return const SkeletonList();
          }
          if (state is ProjectFailure) {
            return ErrorState(
              message: state.message,
              onRetry: () => context.read<ProjectBloc>().add(const ProjectsRequested()),
            );
          }

          final bool showArchived =
              state is ProjectSuccess ? state.showArchived : (state as ProjectEmpty).showArchived;
          final List<Project> projects = state is ProjectSuccess ? state.projects : <Project>[];
          final int activeCount = projects.where((Project p) => !p.archived).length;

          return RefreshIndicator(
            onRefresh: () async =>
                context.read<ProjectBloc>().add(const ProjectsRefreshed()),
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '$activeCount active project${activeCount == 1 ? '' : 's'}',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        FilterChip(
                          label: const Text('Show archived'),
                          selected: showArchived,
                          onSelected: (_) =>
                              context.read<ProjectBloc>().add(const ArchivedProjectsToggled()),
                        ),
                      ],
                    ),
                  ),
                ),
                if (projects.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      title: 'No projects yet',
                      message: 'Create your first project to begin planning.',
                      icon: Icons.folder_open_outlined,
                      actionLabel: currentUser?.isAdmin == true ? 'Create Project' : null,
                      onAction: currentUser?.isAdmin == true
                          ? () => context.push('/projects/create')
                          : null,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    sliver: SliverList.separated(
                      itemCount: projects.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (BuildContext context, int index) {
                        final Project project = projects[index];
                        return _ProjectCardWithTasks(
                          project: project,
                          canManage: currentUser?.isAdmin == true,
                          onTap: () => context.push('/projects/${project.id}/tasks'),
                          onEdit: () =>
                              context.push('/projects/${project.id}/edit', extra: project),
                          onArchive: () =>
                              context.read<ProjectBloc>().add(ProjectArchived(project.id)),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Wraps [ProjectCard] with a lightweight fetch of that project's tasks so
/// the card can show a real completion count. Kept as its own tiny
/// stateful widget rather than baking task-loading into [ProjectBloc], so
/// the projects list stays fast and only pays for task data per visible
/// card.
class _ProjectCardWithTasks extends StatelessWidget {
  const _ProjectCardWithTasks({
    required this.project,
    required this.onTap,
    required this.canManage,
    this.onEdit,
    this.onArchive,
  });

  final Project project;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final TaskRepository taskRepository = context.read<TaskRepository>();
    return FutureBuilder<List<TaskItem>>(
      future: taskRepository.fetchTasks(project.id),
      builder: (BuildContext context, AsyncSnapshot<List<TaskItem>> snapshot) {
        final List<TaskItem> tasks = snapshot.data ?? const <TaskItem>[];
        return ProjectCard(
          project: project,
          tasks: tasks,
          onTap: onTap,
          onEdit: onEdit,
          onArchive: onArchive,
          canManage: canManage,
        );
      },
    );
  }
}
