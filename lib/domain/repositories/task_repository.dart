import '../entities/subtask.dart';
import '../entities/task_item.dart';

/// Contract for reading and writing [TaskItem] and [Subtask] data.
abstract interface class TaskRepository {
  Future<List<TaskItem>> fetchTasks(String projectId);

  Future<TaskItem?> fetchTaskById(String taskId);

  Future<TaskItem> createTask(TaskItem task);

  Future<TaskItem> updateTask(TaskItem task);

  Future<void> deleteTask(String taskId);

  Future<TaskItem> assignStaff(String taskId, List<String> staffIds);

  Future<List<Subtask>> fetchSubtasks(String taskId);

  Future<Subtask> createSubtask(String taskId, Subtask subtask);

  Future<Subtask> updateSubtask(String taskId, Subtask subtask);

  Future<void> deleteSubtask(String taskId, String subtaskId);
}
