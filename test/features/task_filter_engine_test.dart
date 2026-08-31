import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/features/tasks/bloc/task_bloc.dart';

TaskItem _task({
  required String id,
  required String title,
  String description = '',
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  List<String> labels = const <String>[],
  List<String> assigneeIds = const <String>[],
}) {
  final DateTime now = DateTime.now();
  return TaskItem(
    id: id,
    projectId: 'proj-1',
    title: title,
    description: description,
    status: status,
    priority: priority,
    startDate: null,
    dueDate: null,
    estimateHours: 4,
    timeSpentHours: 0,
    labels: labels,
    assigneeIds: assigneeIds,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final List<TaskItem> tasks = <TaskItem>[
    _task(
      id: '1',
      title: 'Fix login bug',
      description: 'Users cannot sign in',
      status: TaskStatus.blocked,
      priority: TaskPriority.critical,
      labels: const <String>['bug'],
      assigneeIds: const <String>['a'],
    ),
    _task(
      id: '2',
      title: 'Design onboarding',
      description: 'New user flow',
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      labels: const <String>['design'],
      assigneeIds: const <String>['b'],
    ),
    _task(
      id: '3',
      title: 'Write tests',
      description: 'Cover the login bug fix',
      status: TaskStatus.done,
      priority: TaskPriority.low,
      labels: const <String>['testing'],
      assigneeIds: const <String>['a', 'b'],
    ),
  ];

  group('TaskFilterEngine.apply — search', () {
    test('returns all tasks when the query is empty', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '',
      );
      expect(result.length, 3);
    });

    test('is case-insensitive and trims surrounding spaces', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '  LOGIN  ',
      );
      // Matches task 1 (title) and task 3 (description mentions "login bug").
      expect(result.map((TaskItem t) => t.id), containsAll(<String>['1', '3']));
    });

    test('matches on title, description and labels', () {
      final List<TaskItem> byTitle = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: 'onboarding',
      );
      final List<TaskItem> byLabel = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: 'testing',
      );
      expect(byTitle.single.id, '2');
      expect(byLabel.single.id, '3');
    });
  });

  group('TaskFilterEngine.apply — status filter', () {
    test('OR logic within the status category', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{TaskStatus.blocked, TaskStatus.done},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '',
      );
      expect(result.map((TaskItem t) => t.id).toSet(), <String>{'1', '3'});
    });
  });

  group('TaskFilterEngine.apply — priority filter', () {
    test('filters to the selected priorities only', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{TaskPriority.critical},
        assigneeIds: const <String>{},
        query: '',
      );
      expect(result.single.id, '1');
    });
  });

  group('TaskFilterEngine.apply — assignee filter', () {
    test('matches a task if any of its assignees is selected', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{'b'},
        query: '',
      );
      expect(result.map((TaskItem t) => t.id).toSet(), <String>{'2', '3'});
    });
  });

  group('TaskFilterEngine.apply — combined filters', () {
    test('combines categories with AND logic', () {
      // Status = done AND assignee = a -> only task 3.
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{TaskStatus.done},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{'a'},
        query: '',
      );
      expect(result.single.id, '3');
    });

    test('always filters from allTasks, never from a previous result', () {
      final List<TaskItem> narrow = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{TaskStatus.done},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '',
      );
      // Re-applying a wider filter against the *original* list should
      // recover tasks excluded by the previous, narrower filter.
      final List<TaskItem> widened = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '',
      );
      expect(narrow.length, 1);
      expect(widened.length, 3);
    });

    test('clearing all filters returns every task', () {
      final List<TaskItem> result = TaskFilterEngine.apply(
        allTasks: tasks,
        statuses: const <TaskStatus>{},
        priorities: const <TaskPriority>{},
        assigneeIds: const <String>{},
        query: '',
      );
      expect(result, tasks);
    });
  });
}
