import 'package:equatable/equatable.dart';

import 'task_item.dart';

/// Aggregated, computed statistics for a single project. This entity is
/// derived data — it is never persisted directly, only calculated on
/// demand from the current set of tasks.
class ProjectReport extends Equatable {
  const ProjectReport({
    required this.totalTasks,
    required this.doneTasks,
    required this.inProgressTasks,
    required this.blockedTasks,
    required this.overdueTasks,
    required this.completionPercentage,
    required this.openTasksByAssignee,
    required this.tasksByStatus,
  });

  final int totalTasks;
  final int doneTasks;
  final int inProgressTasks;
  final int blockedTasks;
  final int overdueTasks;
  final double completionPercentage;
  final Map<String, int> openTasksByAssignee;
  final Map<TaskStatus, int> tasksByStatus;

  factory ProjectReport.empty() {
    return ProjectReport(
      totalTasks: 0,
      doneTasks: 0,
      inProgressTasks: 0,
      blockedTasks: 0,
      overdueTasks: 0,
      completionPercentage: 0,
      openTasksByAssignee: const <String, int>{},
      tasksByStatus: <TaskStatus, int>{for (final TaskStatus s in TaskStatus.values) s: 0},
    );
  }

  @override
  List<Object?> get props => <Object?>[
        totalTasks,
        doneTasks,
        inProgressTasks,
        blockedTasks,
        overdueTasks,
        completionPercentage,
        openTasksByAssignee,
        tasksByStatus,
      ];
}
