import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:taskflow/data/local/hive_service.dart';
import 'package:taskflow/data/repositories/hive_task_repository.dart';
import 'package:taskflow/domain/entities/subtask.dart';
import 'package:taskflow/domain/entities/task_item.dart';

void main() {
  late Directory tempDir;
  late HiveTaskRepository repository;

  TaskItem buildTask({String id = 't1', String projectId = 'proj-1'}) {
    final DateTime now = DateTime(2026, 1, 1);
    return TaskItem(
      id: id,
      projectId: projectId,
      title: 'Test Task',
      description: 'Description',
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      startDate: null,
      dueDate: null,
      estimateHours: 5,
      timeSpentHours: 0,
      labels: const <String>['label-a'],
      assigneeIds: const <String>[],
      createdAt: now,
      updatedAt: now,
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('taskflow_test_');
    Hive.init(tempDir.path);
    final int suffix = tempDir.path.hashCode;
    HiveService.instance.tasksBox =
        await Hive.openBox<Map<dynamic, dynamic>>('tasks_box_test_$suffix');
    HiveService.instance.subtasksBox =
        await Hive.openBox<Map<dynamic, dynamic>>('subtasks_box_test_$suffix');
    repository = HiveTaskRepository(HiveService.instance);
  });

  tearDown(() async {
    await HiveService.instance.tasksBox.deleteFromDisk();
    await HiveService.instance.subtasksBox.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('createTask then fetchTasks(projectId) returns only that project\'s tasks', () async {
    await repository.createTask(buildTask(id: 't1', projectId: 'proj-1'));
    await repository.createTask(buildTask(id: 't2', projectId: 'proj-2'));

    final List<TaskItem> result = await repository.fetchTasks('proj-1');

    expect(result.map((TaskItem t) => t.id), <String>['t1']);
  });

  test('updateTask bumps updatedAt and persists changes', () async {
    final TaskItem original = buildTask();
    await repository.createTask(original);

    final TaskItem updated = await repository.updateTask(
      original.copyWith(status: TaskStatus.done),
    );

    expect(updated.status, TaskStatus.done);
    expect(updated.updatedAt.isAfter(original.updatedAt), isTrue);
  });

  test('deleteTask also deletes its subtasks', () async {
    final TaskItem task = buildTask();
    await repository.createTask(task);
    await repository.createSubtask(
      task.id,
      Subtask(id: 's1', taskId: task.id, title: 'Sub 1', status: TaskStatus.todo),
    );

    await repository.deleteTask(task.id);

    expect(await repository.fetchTaskById(task.id), isNull);
    expect(await repository.fetchSubtasks(task.id), isEmpty);
  });

  test('assignStaff de-duplicates assignee ids', () async {
    final TaskItem task = buildTask();
    await repository.createTask(task);

    final TaskItem updated =
        await repository.assignStaff(task.id, <String>['a', 'b', 'a']);

    expect(updated.assigneeIds.toSet(), <String>{'a', 'b'});
    expect(updated.assigneeIds.length, 2);
  });

  test('createSubtask, updateSubtask and deleteSubtask round-trip correctly', () async {
    final TaskItem task = buildTask();
    await repository.createTask(task);

    final Subtask created = await repository.createSubtask(
      task.id,
      Subtask(id: 's1', taskId: task.id, title: 'Sub 1', status: TaskStatus.todo),
    );
    expect(created.title, 'Sub 1');

    final Subtask updated =
        await repository.updateSubtask(task.id, created.copyWith(status: TaskStatus.done));
    expect(updated.isDone, isTrue);

    await repository.deleteSubtask(task.id, updated.id);
    expect(await repository.fetchSubtasks(task.id), isEmpty);
  });
}
