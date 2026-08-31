import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/extensions/date_extensions.dart';
import '../../../core/widgets/assignee_avatar_stack.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/priority_badge.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/subtask.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../settings/cubit/current_user_cubit.dart';

const Uuid _uuid = Uuid();

class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({required this.taskId, super.key});

  final String taskId;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  TaskItem? _task;
  List<Subtask> _subtasks = <Subtask>[];
  List<Staff> _staff = <Staff>[];
  bool _loading = true;
  bool _error = false;

  late TaskRepository _taskRepository;
  late StaffRepository _staffRepository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _taskRepository = context.read<TaskRepository>();
    _staffRepository = context.read<StaffRepository>();
  }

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
      final TaskItem? task = await _taskRepository.fetchTaskById(widget.taskId);
      if (task == null) {
        setState(() {
          _loading = false;
          _error = true;
        });
        return;
      }
      final List<Subtask> subtasks = await _taskRepository.fetchSubtasks(widget.taskId);
      final List<Staff> staff = await _staffRepository.fetchStaff();
      if (!mounted) return;
      setState(() {
        _task = task;
        _subtasks = subtasks;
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

  List<Staff> get _assignees =>
      _staff.where((Staff s) => _task?.assigneeIds.contains(s.id) ?? false).toList();

  Future<void> _changeStatus(TaskStatus status) async {
    final TaskItem? current = _task;
    if (current == null) return;
    final TaskItem updated = await _taskRepository.updateTask(current.copyWith(status: status));
    if (!mounted) return;
    setState(() => _task = updated);
  }

  Future<void> _changeTimeSpent() async {
    final TaskItem? current = _task;
    if (current == null) return;
    final TextEditingController controller =
        TextEditingController(text: current.timeSpentHours.toString());
    final double? result = await showDialog<double>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Update time spent'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'hours'),
          autofocus: true,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final double? parsed = double.tryParse(controller.text.trim());
              Navigator.of(dialogContext).pop(parsed != null && parsed >= 0 ? parsed : null);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final TaskItem updated =
        await _taskRepository.updateTask(current.copyWith(timeSpentHours: result));
    if (!mounted) return;
    setState(() => _task = updated);
  }

  Future<void> _deleteTask() async {
    final bool confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete task?',
      message: 'This will permanently delete this task and its subtasks.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    await _taskRepository.deleteTask(widget.taskId);
    if (!mounted) return;
    context.pop();
  }

  Future<void> _addOrEditSubtask({Subtask? existing}) async {
    final TextEditingController controller = TextEditingController(text: existing?.title ?? '');
    final String? title = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(existing == null ? 'New subtask' : 'Edit subtask'),
        content: TextField(controller: controller, autofocus: true),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final String trimmed = controller.text.trim();
              Navigator.of(dialogContext).pop(trimmed.isEmpty ? null : trimmed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (title == null) return;

    if (existing == null) {
      await _taskRepository.createSubtask(
        widget.taskId,
        Subtask(id: _uuid.v4(), taskId: widget.taskId, title: title, status: TaskStatus.todo),
      );
    } else {
      await _taskRepository.updateSubtask(widget.taskId, existing.copyWith(title: title));
    }
    await _load();
  }

  Future<void> _toggleSubtask(Subtask subtask) async {
    final TaskStatus next = subtask.isDone ? TaskStatus.todo : TaskStatus.done;
    await _taskRepository.updateSubtask(widget.taskId, subtask.copyWith(status: next));
    await _load();
  }

  Future<void> _deleteSubtask(Subtask subtask) async {
    final bool confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete subtask?',
      message: 'This action cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    await _taskRepository.deleteSubtask(widget.taskId, subtask.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = context.watch<CurrentUserCubit>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: <Widget>[
          if (_task != null && isAdmin) ...<Widget>[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/tasks/${widget.taskId}/edit', extra: _task),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleteTask,
            ),
          ],
        ],
      ),
      body: _buildBody(context, isAdmin),
    );
  }

  Widget _buildBody(BuildContext context, bool isAdmin) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error || _task == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text("Couldn't load this task."),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    final TaskItem task = _task!;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double progress = task.estimateHours <= 0
        ? 0
        : (task.timeSpentHours / task.estimateHours).clamp(0, 1).toDouble();
    final int doneSubtasks = _subtasks.where((Subtask s) => s.isDone).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(task.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              StatusBadge(status: task.status),
              PriorityBadge(priority: task.priority),
              if (task.isOverdue)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.warning_amber_rounded, size: 14, color: scheme.error),
                      const SizedBox(width: 4),
                      Text('Overdue', style: TextStyle(color: scheme.error, fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
          if (task.description.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Text(task.description, style: Theme.of(context).textTheme.bodyMedium),
          ],
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: _LabeledValue(label: 'Start date', value: task.startDate.toDisplayDateOrDash())),
                      Expanded(child: _LabeledValue(label: 'Due date', value: task.dueDate.toDisplayDateOrDash())),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('Time tracked', style: Theme.of(context).textTheme.labelLarge),
                      TextButton(onPressed: _changeTimeSpent, child: const Text('Update')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(value: progress, minHeight: 8),
                  ),
                  const SizedBox(height: 6),
                  Text('${task.timeSpentHours}h of ${task.estimateHours}h estimated'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (task.labels.isNotEmpty) ...<Widget>[
            Text('Labels', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[for (final String label in task.labels) Chip(label: Text(label))],
            ),
            const SizedBox(height: 16),
          ],
          Text('Assigned staff', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          AssigneeAvatarStack(staff: _assignees, size: 32),
          const SizedBox(height: 24),
          Text('Update status', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final TaskStatus status in TaskStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: task.status == status,
                  onSelected: (_) => _changeStatus(status),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Subtasks ($doneSubtasks/${_subtasks.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: () => _addOrEditSubtask(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
            ],
          ),
          if (_subtasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No subtasks yet.', style: TextStyle(color: scheme.onSurfaceVariant)),
            )
          else
            for (final Subtask subtask in _subtasks)
              Card(
                margin: const EdgeInsets.only(top: 8),
                child: CheckboxListTile(
                  value: subtask.isDone,
                  onChanged: (_) => _toggleSubtask(subtask),
                  title: Text(
                    subtask.title,
                    style: TextStyle(
                      decoration: subtask.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  secondary: isAdmin
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteSubtask(subtask),
                        )
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
        ],
      ),
    );
  }
}

class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
