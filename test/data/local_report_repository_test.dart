import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/data/repositories/local_report_repository.dart';
import 'package:taskflow/domain/entities/project_report.dart';
import 'package:taskflow/domain/entities/task_item.dart';

TaskItem _task({
  required String id,
  required TaskStatus status,
  DateTime? dueDate,
  List<String> assigneeIds = const <String>[],
}) {
  final DateTime now = DateTime.now();
  return TaskItem(
    id: id,
    projectId: 'proj-1',
    title: 'Task $id',
    description: '',
    status: status,
    priority: TaskPriority.medium,
    startDate: null,
    dueDate: dueDate,
    estimateHours: 4,
    timeSpentHours: 1,
    labels: const <String>[],
    assigneeIds: assigneeIds,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('LocalReportRepository.computeReport', () {
    test('returns an empty report when there are no tasks', () {
      final ProjectReport report = LocalReportRepository.computeReport(<TaskItem>[]);

      expect(report.totalTasks, 0);
      expect(report.completionPercentage, 0);
      expect(report.openTasksByAssignee, isEmpty);
    });

    test('computes completion percentage as done / total * 100', () {
      final List<TaskItem> tasks = <TaskItem>[
        _task(id: '1', status: TaskStatus.done),
        _task(id: '2', status: TaskStatus.done),
        _task(id: '3', status: TaskStatus.todo),
        _task(id: '4', status: TaskStatus.inProgress),
      ];

      final ProjectReport report = LocalReportRepository.computeReport(tasks);

      expect(report.totalTasks, 4);
      expect(report.doneTasks, 2);
      expect(report.completionPercentage, 50);
    });

    test('counts a task as overdue only when not done, has a due date in the past', () {
      final DateTime past = DateTime.now().subtract(const Duration(days: 2));
      final DateTime future = DateTime.now().add(const Duration(days: 2));

      final List<TaskItem> tasks = <TaskItem>[
        _task(id: '1', status: TaskStatus.todo, dueDate: past), // overdue
        _task(id: '2', status: TaskStatus.done, dueDate: past), // done -> not overdue
        _task(id: '3', status: TaskStatus.inProgress, dueDate: future), // not due yet
        _task(id: '4', status: TaskStatus.blocked, dueDate: null), // no due date
      ];

      final ProjectReport report = LocalReportRepository.computeReport(tasks);

      expect(report.overdueTasks, 1);
    });

    test('builds a tasksByStatus map covering every status, defaulting to zero', () {
      final List<TaskItem> tasks = <TaskItem>[
        _task(id: '1', status: TaskStatus.blocked),
      ];

      final ProjectReport report = LocalReportRepository.computeReport(tasks);

      expect(report.tasksByStatus[TaskStatus.blocked], 1);
      expect(report.tasksByStatus[TaskStatus.done], 0);
      expect(report.tasksByStatus.length, TaskStatus.values.length);
    });

    test('counts an open task once per assignee when it has multiple assignees', () {
      final List<TaskItem> tasks = <TaskItem>[
        _task(
          id: '1',
          status: TaskStatus.inProgress,
          assigneeIds: const <String>['staff-a', 'staff-b'],
        ),
        _task(id: '2', status: TaskStatus.done, assigneeIds: const <String>['staff-a']),
      ];

      final ProjectReport report = LocalReportRepository.computeReport(tasks);

      expect(report.openTasksByAssignee['staff-a'], 1);
      expect(report.openTasksByAssignee['staff-b'], 1);
      // Done task should not contribute, even though staff-a is assigned.
      expect(report.openTasksByAssignee['staff-a'], isNot(2));
    });

    test('excludes unassigned open tasks from the assignee breakdown', () {
      final List<TaskItem> tasks = <TaskItem>[
        _task(id: '1', status: TaskStatus.todo, assigneeIds: const <String>[]),
      ];

      final ProjectReport report = LocalReportRepository.computeReport(tasks);

      expect(report.openTasksByAssignee, isEmpty);
    });
  });

  group('TaskItem.isOverdue', () {
    test('is true only when not done and due date has passed', () {
      final TaskItem overdue = _task(
        id: '1',
        status: TaskStatus.todo,
        dueDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      final TaskItem doneButPastDue = _task(
        id: '2',
        status: TaskStatus.done,
        dueDate: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(overdue.isOverdue, isTrue);
      expect(doneButPastDue.isOverdue, isFalse);
    });
  });
}
