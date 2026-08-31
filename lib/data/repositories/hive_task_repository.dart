import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/subtask.dart';
import '../../domain/entities/task_item.dart';
import '../../domain/repositories/task_repository.dart';
import '../local/hive_service.dart';

class HiveTaskRepository implements TaskRepository {
  HiveTaskRepository(this._hiveService);

  final HiveService _hiveService;

  Future<void> _simulateLatency() {
    return Future<void>.delayed(const Duration(milliseconds: AppConstants.defaultLatencyMs));
  }

  @override
  Future<List<TaskItem>> fetchTasks(String projectId) async {
    await _simulateLatency();
    try {
      final List<TaskItem> tasks = _hiveService.tasksBox.values
          .map(TaskItem.fromMap)
          .where((TaskItem t) => t.projectId == projectId)
          .toList()
        ..sort((TaskItem a, TaskItem b) => b.createdAt.compareTo(a.createdAt));
      return tasks;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't load tasks."));
    }
  }

  @override
  Future<TaskItem?> fetchTaskById(String taskId) async {
    await _simulateLatency();
    final Map<dynamic, dynamic>? map = _hiveService.tasksBox.get(taskId);
    if (map == null) return null;
    return TaskItem.fromMap(map);
  }

  @override
  Future<TaskItem> createTask(TaskItem task) async {
    await _simulateLatency();
    try {
      await _hiveService.tasksBox.put(task.id, task.toMap());
      return task;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't create the task."));
    }
  }

  @override
  Future<TaskItem> updateTask(TaskItem task) async {
    await _simulateLatency();
    if (!_hiveService.tasksBox.containsKey(task.id)) {
      throw RepositoryException(const NotFoundFailure('Task not found.'));
    }
    try {
      final TaskItem updated = task.copyWith(updatedAt: DateTime.now());
      await _hiveService.tasksBox.put(task.id, updated.toMap());
      return updated;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't update the task."));
    }
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _simulateLatency();
    try {
      await _hiveService.tasksBox.delete(taskId);
      final Iterable<dynamic> subtaskKeys = _hiveService.subtasksBox.keys.where((dynamic key) {
        final Map<dynamic, dynamic>? map = _hiveService.subtasksBox.get(key);
        return map != null && map['taskId'] == taskId;
      });
      await _hiveService.subtasksBox.deleteAll(subtaskKeys);
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't delete the task."));
    }
  }

  @override
  Future<TaskItem> assignStaff(String taskId, List<String> staffIds) async {
    await _simulateLatency();
    final Map<dynamic, dynamic>? map = _hiveService.tasksBox.get(taskId);
    if (map == null) {
      throw RepositoryException(const NotFoundFailure('Task not found.'));
    }
    final List<String> unique = staffIds.toSet().toList();
    final TaskItem updated =
        TaskItem.fromMap(map).copyWith(assigneeIds: unique, updatedAt: DateTime.now());
    try {
      await _hiveService.tasksBox.put(taskId, updated.toMap());
      return updated;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't update assignees."));
    }
  }

  @override
  Future<List<Subtask>> fetchSubtasks(String taskId) async {
    await _simulateLatency();
    try {
      return _hiveService.subtasksBox.values
          .map(Subtask.fromMap)
          .where((Subtask s) => s.taskId == taskId)
          .toList();
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't load subtasks."));
    }
  }

  @override
  Future<Subtask> createSubtask(String taskId, Subtask subtask) async {
    await _simulateLatency();
    try {
      final Subtask toStore = subtask.copyWith(taskId: taskId);
      await _hiveService.subtasksBox.put(toStore.id, toStore.toMap());
      return toStore;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't create the subtask."));
    }
  }

  @override
  Future<Subtask> updateSubtask(String taskId, Subtask subtask) async {
    await _simulateLatency();
    if (!_hiveService.subtasksBox.containsKey(subtask.id)) {
      throw RepositoryException(const NotFoundFailure('Subtask not found.'));
    }
    try {
      final Subtask toStore = subtask.copyWith(taskId: taskId);
      await _hiveService.subtasksBox.put(toStore.id, toStore.toMap());
      return toStore;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't update the subtask."));
    }
  }

  @override
  Future<void> deleteSubtask(String taskId, String subtaskId) async {
    await _simulateLatency();
    try {
      await _hiveService.subtasksBox.delete(subtaskId);
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't delete the subtask."));
    }
  }
}
