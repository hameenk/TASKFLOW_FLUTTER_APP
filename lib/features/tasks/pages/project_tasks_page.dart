import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/project_repository.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../settings/cubit/current_user_cubit.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/task_card.dart';

enum _ViewMode { list, board }

class ProjectTasksPage extends StatefulWidget {
  const ProjectTasksPage({required this.projectId, super.key});

  final String projectId;

  @override
  State<ProjectTasksPage> createState() => _ProjectTasksPageState();
}

class _ProjectTasksPageState extends State<ProjectTasksPage> {
  final TextEditingController _searchController = TextEditingController();
  _ViewMode _viewMode = _ViewMode.list;

  // Data loaded directly from repositories (no BLoC dependency).
  bool _loading = true;
  bool _error = false;
  List<TaskItem> _allTasks = <TaskItem>[];
  List<TaskItem> _visibleTasks = <TaskItem>[];
  List<Staff> _staff = <Staff>[];
  Project? _project;

  // Local filter state.
  String _searchQuery = '';
  Set<TaskStatus> _selectedStatuses = <TaskStatus>{};
  Set<TaskPriority> _selectedPriorities = <TaskPriority>{};
  Set<String> _selectedAssigneeIds = <String>{};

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
      final TaskRepository taskRepo = context.read<TaskRepository>();
      final StaffRepository staffRepo = context.read<StaffRepository>();
      final ProjectRepository projectRepo = context.read<ProjectRepository>();

      final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
        taskRepo.fetchTasks(widget.projectId),
        staffRepo.fetchStaff(),
        projectRepo.fetchProjects(includeArchived: true),
      ]);

      final List<TaskItem> tasks = results[0] as List<TaskItem>;
      final List<Staff> staff = results[1] as List<Staff>;
      final List<Project> projects = results[2] as List<Project>;

      if (!mounted) return;
      setState(() {
        _allTasks = tasks;
        _staff = staff;
        _project = projects.where((Project p) => p.id == widget.projectId).firstOrNull;
        _loading = false;
        _applyFilters();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _applyFilters() {
    List<TaskItem> result = List<TaskItem>.of(_allTasks);

    if (_searchQuery.isNotEmpty) {
      final String q = _searchQuery.toLowerCase();
      result = result
          .where((TaskItem t) =>
              t.title.toLowerCase().contains(q) ||
              t.description.toLowerCase().contains(q))
          .toList();
    }
    if (_selectedStatuses.isNotEmpty) {
      result = result.where((TaskItem t) => _selectedStatuses.contains(t.status)).toList();
    }
    if (_selectedPriorities.isNotEmpty) {
      result = result.where((TaskItem t) => _selectedPriorities.contains(t.priority)).toList();
    }
    if (_selectedAssigneeIds.isNotEmpty) {
      result = result
          .where((TaskItem t) =>
              t.assigneeIds.any((String id) => _selectedAssigneeIds.contains(id)))
          .toList();
    }
    _visibleTasks = result;
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _applyFilters();
    });
  }

  void _toggleStatus(TaskStatus s) {
    setState(() {
      _selectedStatuses.contains(s) ? _selectedStatuses.remove(s) : _selectedStatuses.add(s);
      _applyFilters();
    });
  }

  void _togglePriority(TaskPriority p) {
    setState(() {
      _selectedPriorities.contains(p)
          ? _selectedPriorities.remove(p)
          : _selectedPriorities.add(p);
      _applyFilters();
    });
  }

  void _toggleAssignee(String id) {
    setState(() {
      _selectedAssigneeIds.contains(id)
          ? _selectedAssigneeIds.remove(id)
          : _selectedAssigneeIds.add(id);
      _applyFilters();
    });
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _selectedStatuses = <TaskStatus>{};
      _selectedPriorities = <TaskPriority>{};
      _selectedAssigneeIds = <String>{};
      _applyFilters();
    });
  }

  bool get _hasActiveFilters =>
      _selectedStatuses.isNotEmpty ||
      _selectedPriorities.isNotEmpty ||
      _selectedAssigneeIds.isNotEmpty;

  int get _activeFilterCount =>
      _selectedStatuses.length + _selectedPriorities.length + _selectedAssigneeIds.length;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Staff> _assigneesFor(TaskItem task) =>
      _staff.where((Staff s) => task.assigneeIds.contains(s.id)).toList();

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = context.watch<CurrentUserCubit>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(_project?.name ?? 'Tasks'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh tasks',
            onPressed: _load,
          ),
          IconButton(
            icon: Icon(_viewMode == _ViewMode.list ? Icons.view_kanban_outlined : Icons.view_list_outlined),
            tooltip: 'Toggle view',
            onPressed: () => setState(
              () => _viewMode = _viewMode == _ViewMode.list ? _ViewMode.board : _ViewMode.list,
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push('/projects/${widget.projectId}/tasks/create');
                // Refresh tasks after returning from create screen.
                _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Task'),
            )
          : null,
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              controller: _searchController,
              onChanged: _onSearchChanged,
            ),
          ),
          if (!_loading && !_error && _allTasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => FilterBottomSheet.show(
                      context,
                      selectedStatuses: _selectedStatuses,
                      selectedPriorities: _selectedPriorities,
                      selectedAssigneeIds: _selectedAssigneeIds,
                      staff: _staff,
                      onStatusToggled: _toggleStatus,
                      onPriorityToggled: _togglePriority,
                      onAssigneeToggled: _toggleAssignee,
                      onClear: _clearFilters,
                    ),
                    icon: const Icon(Icons.tune),
                    label: Text(
                      _activeFilterCount > 0
                          ? 'Filters ($_activeFilterCount)'
                          : 'Filters',
                    ),
                  ),
                  if (_hasActiveFilters) ...<Widget>[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear filters'),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '${_visibleTasks.length} of ${_allTasks.length}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildContent(isAdmin)),
        ],
      ),
    );
  }

  Widget _buildContent(bool isAdmin) {
    if (_loading) return const SkeletonList();
    if (_error) {
      return ErrorState(message: "Couldn't load tasks.", onRetry: _load);
    }
    if (_allTasks.isEmpty) {
      return EmptyState(
        title: 'No tasks yet',
        message: 'Create the first task for this project.',
        icon: Icons.task_alt_outlined,
        actionLabel: isAdmin ? 'Create Task' : null,
        onAction: isAdmin
            ? () async {
                await context.push('/projects/${widget.projectId}/tasks/create');
                _load();
              }
            : null,
      );
    }
    if (_visibleTasks.isEmpty) {
      return EmptyState(
        title: 'No tasks found',
        message: 'Try adjusting or clearing your filters.',
        icon: Icons.filter_alt_off_outlined,
        actionLabel: 'Clear filters',
        onAction: _clearFilters,
      );
    }

    if (_viewMode == _ViewMode.list) {
      return RefreshIndicator(
        onRefresh: _load,
        child: _TaskListView(
          tasks: _visibleTasks,
          assigneesFor: _assigneesFor,
          projectId: widget.projectId,
          onReturn: _load,
        ),
      );
    }

    return _TaskBoardView(
      tasks: _visibleTasks,
      assigneesFor: _assigneesFor,
      projectId: widget.projectId,
      onReturn: _load,
    );
  }
}

class _TaskListView extends StatelessWidget {
  const _TaskListView({
    required this.tasks,
    required this.assigneesFor,
    required this.projectId,
    required this.onReturn,
  });

  final List<TaskItem> tasks;
  final List<Staff> Function(TaskItem) assigneesFor;
  final String projectId;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final TaskItem task = tasks[index];
        return TaskCard(
          task: task,
          assignees: assigneesFor(task),
          onTap: () async {
            await context.push('/tasks/${task.id}');
            onReturn();
          },
        );
      },
    );
  }
}

class _TaskBoardView extends StatelessWidget {
  const _TaskBoardView({
    required this.tasks,
    required this.assigneesFor,
    required this.projectId,
    required this.onReturn,
  });

  final List<TaskItem> tasks;
  final List<Staff> Function(TaskItem) assigneesFor;
  final String projectId;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final TaskStatus status in TaskStatus.values)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 280,
                child: _BoardColumn(
                  status: status,
                  tasks: tasks.where((TaskItem t) => t.status == status).toList(),
                  assigneesFor: assigneesFor,
                  onReturn: onReturn,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BoardColumn extends StatelessWidget {
  const _BoardColumn({
    required this.status,
    required this.tasks,
    required this.assigneesFor,
    required this.onReturn,
  });

  final TaskStatus status;
  final List<TaskItem> tasks;
  final List<Staff> Function(TaskItem) assigneesFor;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.statusColor(status),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${status.label} (${tasks.length})',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final TaskItem task in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TaskCard(
              task: task,
              assignees: assigneesFor(task),
              onTap: () async {
                await context.push('/tasks/${task.id}');
                onReturn();
              },
            ),
          ),
      ],
    );
  }
}
