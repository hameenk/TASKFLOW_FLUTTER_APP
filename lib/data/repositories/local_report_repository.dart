import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/project_report.dart';
import '../../domain/entities/task_item.dart';
import '../../domain/repositories/report_repository.dart';
import '../local/hive_service.dart';

/// Computes a [ProjectReport] on demand from the current task data. There
/// is no separate "reports" table — the report is always derived fresh so
/// it can never drift from the underlying tasks.
class LocalReportRepository implements ReportRepository {
  LocalReportRepository(this._hiveService);

  final HiveService _hiveService;

  Future<void> _simulateLatency() {
    return Future<void>.delayed(const Duration(milliseconds: AppConstants.defaultLatencyMs));
  }

  @override
  Future<ProjectReport> projectStatus(String projectId) async {
    await _simulateLatency();
    try {
      final List<TaskItem> tasks = _hiveService.tasksBox.values
          .map(TaskItem.fromMap)
          .where((TaskItem t) => t.projectId == projectId)
          .toList();
      return computeReport(tasks);
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't build the report."));
    }
  }

  /// Pure calculation extracted so it can be unit tested without touching
  /// Hive at all.
  static ProjectReport computeReport(List<TaskItem> tasks) {
    if (tasks.isEmpty) return ProjectReport.empty();

    final int total = tasks.length;
    final int done = tasks.where((TaskItem t) => t.status == TaskStatus.done).length;
    final int inProgress =
        tasks.where((TaskItem t) => t.status == TaskStatus.inProgress).length;
    final int blocked = tasks.where((TaskItem t) => t.status == TaskStatus.blocked).length;
    final int overdue = tasks.where((TaskItem t) => t.isOverdue).length;
    final double completion = total == 0 ? 0 : (done / total) * 100;

    final Map<TaskStatus, int> byStatus = <TaskStatus, int>{
      for (final TaskStatus s in TaskStatus.values) s: 0,
    };
    for (final TaskItem t in tasks) {
      byStatus[t.status] = (byStatus[t.status] ?? 0) + 1;
    }

    final Map<String, int> openByAssignee = <String, int>{};
    for (final TaskItem t in tasks.where((TaskItem t) => t.isOpen)) {
      if (t.assigneeIds.isEmpty) continue;
      for (final String assigneeId in t.assigneeIds) {
        openByAssignee[assigneeId] = (openByAssignee[assigneeId] ?? 0) + 1;
      }
    }

    return ProjectReport(
      totalTasks: total,
      doneTasks: done,
      inProgressTasks: inProgress,
      blockedTasks: blocked,
      overdueTasks: overdue,
      completionPercentage: completion,
      openTasksByAssignee: openByAssignee,
      tasksByStatus: byStatus,
    );
  }
}
