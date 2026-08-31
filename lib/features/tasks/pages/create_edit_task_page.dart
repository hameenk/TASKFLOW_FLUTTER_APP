import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/extensions/date_extensions.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../bloc/task_bloc.dart';

const Uuid _uuid = Uuid();

class CreateEditTaskPage extends StatefulWidget {
  const CreateEditTaskPage({required this.projectId, super.key, this.existingTask});

  final String projectId;
  final TaskItem? existingTask;

  bool get isEditing => existingTask != null;

  @override
  State<CreateEditTaskPage> createState() => _CreateEditTaskPageState();
}

class _CreateEditTaskPageState extends State<CreateEditTaskPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController =
      TextEditingController(text: widget.existingTask?.title ?? '');
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.existingTask?.description ?? '');
  late final TextEditingController _estimateController =
      TextEditingController(text: widget.existingTask?.estimateHours.toString() ?? '0');
  late final TextEditingController _timeSpentController =
      TextEditingController(text: widget.existingTask?.timeSpentHours.toString() ?? '0');
  late final TextEditingController _labelsController =
      TextEditingController(text: widget.existingTask?.labels.join(', ') ?? '');

  late TaskStatus _status = widget.existingTask?.status ?? TaskStatus.todo;
  late TaskPriority _priority = widget.existingTask?.priority ?? TaskPriority.medium;
  DateTime? _startDate;
  DateTime? _dueDate;
  late Set<String> _selectedAssigneeIds =
      Set<String>.from(widget.existingTask?.assigneeIds ?? <String>[]);

  List<Staff> _staff = <Staff>[];
  bool _loadingStaff = true;
  bool _submitting = false;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    _startDate = widget.existingTask?.startDate;
    _dueDate = widget.existingTask?.dueDate;
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    final StaffRepository repository = context.read<StaffRepository>();
    final List<Staff> staff = await repository.fetchStaff();
    if (!mounted) return;
    setState(() {
      _staff = staff;
      _loadingStaff = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _estimateController.dispose();
    _timeSpentController.dispose();
    _labelsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final DateTime initial = (isStart ? _startDate : _dueDate) ?? DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _dueDate = picked;
      }
      _dateError = null;
    });
  }

  List<String> _parseLabels() {
    return _labelsController.text
        .split(',')
        .map((String label) => label.trim())
        .where((String label) => label.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _submit() async {
    setState(() => _dateError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_startDate != null && _dueDate != null && _dueDate!.isBefore(_startDate!)) {
      setState(() => _dateError = 'Due date cannot be earlier than start date.');
      return;
    }

    setState(() => _submitting = true);

    final double estimate = double.tryParse(_estimateController.text.trim()) ?? 0;
    final double timeSpent = double.tryParse(_timeSpentController.text.trim()) ?? 0;
    final DateTime now = DateTime.now();

    final TaskItem task = widget.isEditing
        ? widget.existingTask!.copyWith(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            status: _status,
            priority: _priority,
            startDate: _startDate,
            dueDate: _dueDate,
            estimateHours: estimate,
            timeSpentHours: timeSpent,
            labels: _parseLabels(),
            assigneeIds: _selectedAssigneeIds.toList(),
          )
        : TaskItem(
            id: _uuid.v4(),
            projectId: widget.projectId,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            status: _status,
            priority: _priority,
            startDate: _startDate,
            dueDate: _dueDate,
            estimateHours: estimate,
            timeSpentHours: timeSpent,
            labels: _parseLabels(),
            assigneeIds: _selectedAssigneeIds.toList(),
            createdAt: now,
            updatedAt: now,
          );

    final TaskRepository taskRepo = context.read<TaskRepository>();
    if (widget.isEditing) {
      await taskRepo.updateTask(task);
      if (!mounted) return;
      context.read<TaskBloc>().add(TaskUpdated(task));
    } else {
      await taskRepo.createTask(task);
      if (!mounted) return;
      context.read<TaskBloc>().add(TaskCreated(task));
    }

    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Task' : 'New Task')),
      body: _loadingStaff
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  _SectionHeader('Task information'),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Title',
                    controller: _titleController,
                    hint: 'What needs to be done?',
                    validator: (String? v) =>
                        (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Description',
                    controller: _descriptionController,
                    hint: 'Add more detail (optional)',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(child: _StatusDropdown(value: _status, onChanged: (TaskStatus s) => setState(() => _status = s))),
                      const SizedBox(width: 12),
                      Expanded(child: _PriorityDropdown(value: _priority, onChanged: (TaskPriority p) => setState(() => _priority = p))),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _SectionHeader('Planning'),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: AppTextField(
                          label: 'Start date',
                          readOnly: true,
                          controller: TextEditingController(text: _startDate.toDisplayDateOrDash()),
                          onTap: () => _pickDate(isStart: true),
                          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Due date',
                          readOnly: true,
                          controller: TextEditingController(text: _dueDate.toDisplayDateOrDash()),
                          onTap: () => _pickDate(isStart: false),
                          suffixIcon: const Icon(Icons.event_outlined, size: 18),
                        ),
                      ),
                    ],
                  ),
                  if (_dateError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(_dateError!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: AppTextField(
                          label: 'Estimate (hours)',
                          controller: _estimateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (String? v) {
                            final double? parsed = double.tryParse((v ?? '').trim());
                            if (parsed == null) return 'Enter a valid number';
                            if (parsed < 0) return 'Cannot be negative';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Time spent (hours)',
                          controller: _timeSpentController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (String? v) {
                            final double? parsed = double.tryParse((v ?? '').trim());
                            if (parsed == null) return 'Enter a valid number';
                            if (parsed < 0) return 'Cannot be negative';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Labels',
                    controller: _labelsController,
                    hint: 'Comma-separated, e.g. bug, backend',
                  ),
                  const SizedBox(height: 28),
                  _SectionHeader('Assignment'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final Staff s in _staff)
                        FilterChip(
                          label: Text(s.name),
                          selected: _selectedAssigneeIds.contains(s.id),
                          onSelected: (bool selected) {
                            setState(() {
                              if (selected) {
                                _selectedAssigneeIds.add(s.id);
                              } else {
                                _selectedAssigneeIds.remove(s.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  PrimaryButton(
                    label: widget.isEditing ? 'Save changes' : 'Create task',
                    isLoading: _submitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({required this.value, required this.onChanged});

  final TaskStatus value;
  final ValueChanged<TaskStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Status', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<TaskStatus>(
          value: value,
          items: <DropdownMenuItem<TaskStatus>>[
            for (final TaskStatus s in TaskStatus.values)
              DropdownMenuItem<TaskStatus>(value: s, child: Text(s.label)),
          ],
          onChanged: (TaskStatus? v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}

class _PriorityDropdown extends StatelessWidget {
  const _PriorityDropdown({required this.value, required this.onChanged});

  final TaskPriority value;
  final ValueChanged<TaskPriority> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Priority', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<TaskPriority>(
          value: value,
          items: <DropdownMenuItem<TaskPriority>>[
            for (final TaskPriority p in TaskPriority.values)
              DropdownMenuItem<TaskPriority>(value: p, child: Text(p.label)),
          ],
          onChanged: (TaskPriority? v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
