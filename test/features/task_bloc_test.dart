import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/failures.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/features/tasks/bloc/task_bloc.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

TaskItem _task({
  required String id,
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  String title = 'Task',
}) {
  final DateTime now = DateTime(2026, 1, 1);
  return TaskItem(
    id: id,
    projectId: 'proj-1',
    title: title,
    description: '',
    status: status,
    priority: priority,
    startDate: null,
    dueDate: null,
    estimateHours: 4,
    timeSpentHours: 0,
    labels: const <String>[],
    assigneeIds: const <String>[],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late MockTaskRepository repository;

  setUpAll(() {
    registerFallbackValue(_task(id: 'fallback'));
  });

  setUp(() {
    repository = MockTaskRepository();
  });

  blocTest<TaskBloc, TaskState>(
    'emits [Loading, Success] with allTasks == visibleTasks on first load',
    build: () {
      when(() => repository.fetchTasks('proj-1'))
          .thenAnswer((_) async => <TaskItem>[_task(id: '1')]);
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) => bloc.add(const TasksRequested('proj-1')),
    expect: () => <Matcher>[
      isA<TaskLoading>(),
      isA<TaskSuccess>()
          .having((TaskSuccess s) => s.allTasks.length, 'allTasks', 1)
          .having((TaskSuccess s) => s.visibleTasks.length, 'visibleTasks', 1),
    ],
  );

  blocTest<TaskBloc, TaskState>(
    'emits [Loading, Failure] when the repository throws',
    build: () {
      when(() => repository.fetchTasks('proj-1'))
          .thenThrow(RepositoryException(const StorageFailure('boom')));
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) => bloc.add(const TasksRequested('proj-1')),
    expect: () => <Matcher>[isA<TaskLoading>(), isA<TaskFailure>()],
  );

  blocTest<TaskBloc, TaskState>(
    'changing status updates the underlying task via the repository',
    build: () {
      when(() => repository.fetchTasks('proj-1'))
          .thenAnswer((_) async => <TaskItem>[_task(id: '1', status: TaskStatus.todo)]);
      when(() => repository.updateTask(any()))
          .thenAnswer((_) async => _task(id: '1', status: TaskStatus.done));
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) async {
      bloc.add(const TasksRequested('proj-1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TaskStatusChanged('1', TaskStatus.done));
    },
    verify: (_) {
      final TaskItem captured = verify(() => repository.updateTask(captureAny())).captured.single as TaskItem;
      expect(captured.status, TaskStatus.done);
    },
  );

  blocTest<TaskBloc, TaskState>(
    'updating time spent calls the repository with the new value',
    build: () {
      when(() => repository.fetchTasks('proj-1'))
          .thenAnswer((_) async => <TaskItem>[_task(id: '1')]);
      when(() => repository.updateTask(any()))
          .thenAnswer((_) async => _task(id: '1').copyWith(timeSpentHours: 3.5));
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) async {
      bloc.add(const TasksRequested('proj-1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TaskTimeSpentChanged('1', 3.5));
    },
    verify: (_) {
      final TaskItem captured = verify(() => repository.updateTask(captureAny())).captured.single as TaskItem;
      expect(captured.timeSpentHours, 3.5);
    },
  );

  blocTest<TaskBloc, TaskState>(
    'applies combined status + search filters deterministically from allTasks',
    build: () {
      when(() => repository.fetchTasks('proj-1')).thenAnswer(
        (_) async => <TaskItem>[
          _task(id: '1', status: TaskStatus.done, title: 'Fix login'),
          _task(id: '2', status: TaskStatus.todo, title: 'Fix layout'),
          _task(id: '3', status: TaskStatus.done, title: 'Write docs'),
        ],
      );
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) async {
      bloc.add(const TasksRequested('proj-1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TaskStatusFilterChanged(TaskStatus.done));
      bloc.add(const TaskSearchChanged('fix'));
    },
    verify: (TaskBloc bloc) {
      final TaskSuccess state = bloc.state as TaskSuccess;
      expect(state.visibleTasks.map((TaskItem t) => t.id), <String>['1']);
    },
  );

  blocTest<TaskBloc, TaskState>(
    'clearing filters restores every task as visible',
    build: () {
      when(() => repository.fetchTasks('proj-1')).thenAnswer(
        (_) async => <TaskItem>[
          _task(id: '1', status: TaskStatus.done),
          _task(id: '2', status: TaskStatus.todo),
        ],
      );
      return TaskBloc(repository);
    },
    act: (TaskBloc bloc) async {
      bloc.add(const TasksRequested('proj-1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TaskStatusFilterChanged(TaskStatus.done));
      bloc.add(const TaskFiltersCleared());
    },
    verify: (TaskBloc bloc) {
      final TaskSuccess state = bloc.state as TaskSuccess;
      expect(state.visibleTasks.length, 2);
      expect(state.hasActiveFilters, isFalse);
    },
  );
}
