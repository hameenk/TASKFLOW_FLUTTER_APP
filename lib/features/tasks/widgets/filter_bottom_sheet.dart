import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/task_item.dart';

/// Bottom sheet allowing status, priority and assignee filtering. All
/// selection state lives in the parent [TaskBloc] — this widget is purely
/// presentational and reports toggles back via callbacks.
class FilterBottomSheet extends StatelessWidget {
  const FilterBottomSheet({
    required this.selectedStatuses,
    required this.selectedPriorities,
    required this.selectedAssigneeIds,
    required this.staff,
    required this.onStatusToggled,
    required this.onPriorityToggled,
    required this.onAssigneeToggled,
    required this.onClear,
    super.key,
  });

  final Set<TaskStatus> selectedStatuses;
  final Set<TaskPriority> selectedPriorities;
  final Set<String> selectedAssigneeIds;
  final List<Staff> staff;
  final ValueChanged<TaskStatus> onStatusToggled;
  final ValueChanged<TaskPriority> onPriorityToggled;
  final ValueChanged<String> onAssigneeToggled;
  final VoidCallback onClear;

  static Future<void> show(
    BuildContext context, {
    required Set<TaskStatus> selectedStatuses,
    required Set<TaskPriority> selectedPriorities,
    required Set<String> selectedAssigneeIds,
    required List<Staff> staff,
    required ValueChanged<TaskStatus> onStatusToggled,
    required ValueChanged<TaskPriority> onPriorityToggled,
    required ValueChanged<String> onAssigneeToggled,
    required VoidCallback onClear,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) => FilterBottomSheet(
        selectedStatuses: selectedStatuses,
        selectedPriorities: selectedPriorities,
        selectedAssigneeIds: selectedAssigneeIds,
        staff: staff,
        onStatusToggled: onStatusToggled,
        onPriorityToggled: onPriorityToggled,
        onAssigneeToggled: onAssigneeToggled,
        onClear: onClear,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (BuildContext context, ScrollController controller) {
        return SafeArea(
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Filters', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(onPressed: onClear, child: const Text('Clear all')),
                ],
              ),
              const SizedBox(height: 12),
              Text('Status', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final TaskStatus status in TaskStatus.values)
                    FilterChip(
                      label: Text(status.label),
                      selected: selectedStatuses.contains(status),
                      avatar: CircleAvatar(
                        backgroundColor: AppColors.statusColor(status),
                        radius: 6,
                      ),
                      onSelected: (_) => onStatusToggled(status),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Priority', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final TaskPriority priority in TaskPriority.values)
                    FilterChip(
                      label: Text(priority.label),
                      selected: selectedPriorities.contains(priority),
                      onSelected: (_) => onPriorityToggled(priority),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Assignee', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final Staff s in staff)
                    FilterChip(
                      label: Text(s.name),
                      selected: selectedAssigneeIds.contains(s.id),
                      onSelected: (_) => onAssigneeToggled(s.id),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Show results'),
              ),
            ],
          ),
        );
      },
    );
  }
}
