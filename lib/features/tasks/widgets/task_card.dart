import 'package:flutter/material.dart';

import '../../../core/extensions/date_extensions.dart';
import '../../../core/widgets/assignee_avatar_stack.dart';
import '../../../core/widgets/priority_badge.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/task_item.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    required this.assignees,
    required this.onTap,
    super.key,
  });

  final TaskItem task;
  final List<Staff> assignees;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      task.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  PriorityBadge(priority: task.priority),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  StatusBadge(status: task.status),
                  if (task.dueDate != null)
                    _InfoChip(
                      icon: task.isOverdue ? Icons.warning_amber_rounded : Icons.event_outlined,
                      label: 'Due ${task.dueDate!.toDisplayDateShort()}',
                      color: task.isOverdue ? scheme.error : null,
                    ),
                  if (task.labels.isNotEmpty)
                    for (final String label in task.labels.take(2))
                      _InfoChip(icon: Icons.label_outline, label: label),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  AssigneeAvatarStack(staff: assignees, size: 26),
                  Text(
                    '${task.timeSpentHours.toStringAsFixed(1)}h / ${task.estimateHours.toStringAsFixed(1)}h',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color effectiveColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: effectiveColor),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11.5, color: effectiveColor, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
