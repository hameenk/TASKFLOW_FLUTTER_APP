import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/project_repository.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../settings/cubit/current_user_cubit.dart';
import '../widgets/task_card.dart';

/// Aggregates tasks assigned to the current demo user across every
/// (non-archived) project. This is the "My Tasks" bottom-nav destination.
class MyTasksPage extends StatefulWidget {
  const MyTasksPage({super.key});

  @override
  State<MyTasksPage> createState() => _MyTasksPageState();
}

class _MyTasksPageState extends State<MyTasksPage> {
  bool _loading = true;
  bool _error = false;
  List<TaskItem> _tasks = <TaskItem>[];
  List<Staff> _staff = <Staff>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final Staff? currentUser = context.read<CurrentUserCubit>().state;
      if (currentUser == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _tasks = <TaskItem>[];
        });
        return;
      }
      final ProjectRepository projectRepository = context.read<ProjectRepository>();
      final TaskRepository taskRepository = context.read<TaskRepository>();
      final StaffRepository staffRepository = context.read<StaffRepository>();

      final List<dynamic> initResults = await Future.wait<dynamic>(<Future<dynamic>>[
        projectRepository.fetchProjects(),
        staffRepository.fetchStaff(),
      ]);

      final List<Project> projects = initResults[0] as List<Project>;
      final List<Staff> staff = initResults[1] as List<Staff>;

      final List<Future<List<TaskItem>>> taskFutures = projects
          .map((Project p) => taskRepository.fetchTasks(p.id))
          .toList();
      final List<List<TaskItem>> allProjectTasks = await Future.wait(taskFutures);

      final List<TaskItem> collected = <TaskItem>[];
      for (final List<TaskItem> projectTasks in allProjectTasks) {
        collected.addAll(
            projectTasks.where((TaskItem t) => t.assigneeIds.contains(currentUser.id)));
      }
      collected.sort((TaskItem a, TaskItem b) {
        if (a.dueDate == null && b.dueDate == null) return 0;
        if (a.dueDate == null) return 1;
        if (b.dueDate == null) return -1;
        return a.dueDate!.compareTo(b.dueDate!);
      });

      if (!mounted) return;
      setState(() {
        _tasks = collected;
        _staff = staff;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  List<Staff> _assigneesFor(TaskItem task) =>
      _staff.where((Staff s) => task.assigneeIds.contains(s.id)).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh tasks',
            onPressed: _load,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const SkeletonList();
    if (_error) return ErrorState(message: "Couldn't load your tasks.", onRetry: _load);
    if (_tasks.isEmpty) {
      return const EmptyState(
        title: 'No tasks assigned',
        message: "You don't have any tasks assigned to you right now.",
        icon: Icons.checklist_rtl_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _tasks.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int index) {
          final TaskItem task = _tasks[index];
          return TaskCard(
            task: task,
            assignees: _assigneesFor(task),
            onTap: () => context.push('/tasks/${task.id}'),
          );
        },
      ),
    );
  }
}
