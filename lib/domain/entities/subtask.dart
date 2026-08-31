import 'package:equatable/equatable.dart';

import 'task_item.dart';

class Subtask extends Equatable {
  const Subtask({
    required this.id,
    required this.taskId,
    required this.title,
    required this.status,
    this.assigneeId,
  });

  final String id;
  final String taskId;
  final String title;
  final TaskStatus status;
  final String? assigneeId;

  bool get isDone => status == TaskStatus.done;

  Subtask copyWith({
    String? id,
    String? taskId,
    String? title,
    TaskStatus? status,
    Object? assigneeId = _sentinel,
  }) {
    return Subtask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      status: status ?? this.status,
      assigneeId: assigneeId == _sentinel ? this.assigneeId : assigneeId as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'taskId': taskId,
      'title': title,
      'status': status.name,
      'assigneeId': assigneeId,
    };
  }

  factory Subtask.fromMap(Map<dynamic, dynamic> map) {
    return Subtask(
      id: map['id'] as String,
      taskId: map['taskId'] as String,
      title: map['title'] as String? ?? '',
      status: TaskStatus.fromName(map['status'] as String? ?? 'todo'),
      assigneeId: map['assigneeId'] as String?,
    );
  }

  @override
  List<Object?> get props => <Object?>[id, taskId, title, status, assigneeId];
}

const Object _sentinel = Object();
