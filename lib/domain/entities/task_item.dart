import 'package:equatable/equatable.dart';

enum TaskStatus {
  todo,
  inProgress,
  blocked,
  inReview,
  done;

  String get label {
    switch (this) {
      case TaskStatus.todo:
        return 'To Do';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.blocked:
        return 'Blocked';
      case TaskStatus.inReview:
        return 'In Review';
      case TaskStatus.done:
        return 'Done';
    }
  }

  static TaskStatus fromName(String name) {
    return TaskStatus.values.firstWhere(
      (TaskStatus s) => s.name == name,
      orElse: () => TaskStatus.todo,
    );
  }
}

enum TaskPriority {
  low,
  medium,
  high,
  critical;

  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.critical:
        return 'Critical';
    }
  }

  static TaskPriority fromName(String name) {
    return TaskPriority.values.firstWhere(
      (TaskPriority p) => p.name == name,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// A single unit of work belonging to a [Project].
///
/// Named `TaskItem` (rather than `Task`) to avoid clashing with Dart's
/// built-in `Future`-adjacent `Task` naming conventions used elsewhere in
/// the Flutter ecosystem.
class TaskItem extends Equatable {
  const TaskItem({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.estimateHours,
    required this.timeSpentHours,
    required this.labels,
    required this.assigneeIds,
    required this.createdAt,
    required this.updatedAt,
    this.startDate,
    this.dueDate,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? startDate;
  final DateTime? dueDate;
  final double estimateHours;
  final double timeSpentHours;
  final List<String> labels;
  final List<String> assigneeIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverdue =>
      status != TaskStatus.done && dueDate != null && dueDate!.isBefore(DateTime.now());

  bool get isOpen => status != TaskStatus.done;

  TaskItem copyWith({
    String? id,
    String? projectId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    Object? startDate = _sentinel,
    Object? dueDate = _sentinel,
    double? estimateHours,
    double? timeSpentHours,
    List<String>? labels,
    List<String>? assigneeIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskItem(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      startDate: startDate == _sentinel ? this.startDate : startDate as DateTime?,
      dueDate: dueDate == _sentinel ? this.dueDate : dueDate as DateTime?,
      estimateHours: estimateHours ?? this.estimateHours,
      timeSpentHours: timeSpentHours ?? this.timeSpentHours,
      labels: labels ?? this.labels,
      assigneeIds: assigneeIds ?? this.assigneeIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'projectId': projectId,
      'title': title,
      'description': description,
      'status': status.name,
      'priority': priority.name,
      'startDate': startDate?.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'estimateHours': estimateHours,
      'timeSpentHours': timeSpentHours,
      'labels': labels,
      'assigneeIds': assigneeIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory TaskItem.fromMap(Map<dynamic, dynamic> map) {
    return TaskItem(
      id: map['id'] as String,
      projectId: map['projectId'] as String,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      status: TaskStatus.fromName(map['status'] as String? ?? 'todo'),
      priority: TaskPriority.fromName(map['priority'] as String? ?? 'medium'),
      startDate: map['startDate'] == null
          ? null
          : DateTime.tryParse(map['startDate'] as String),
      dueDate: map['dueDate'] == null ? null : DateTime.tryParse(map['dueDate'] as String),
      estimateHours: (map['estimateHours'] as num? ?? 0).toDouble(),
      timeSpentHours: (map['timeSpentHours'] as num? ?? 0).toDouble(),
      labels: List<String>.from(map['labels'] as List<dynamic>? ?? <dynamic>[]),
      assigneeIds: List<String>.from(map['assigneeIds'] as List<dynamic>? ?? <dynamic>[]),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        projectId,
        title,
        description,
        status,
        priority,
        startDate,
        dueDate,
        estimateHours,
        timeSpentHours,
        labels,
        assigneeIds,
        createdAt,
        updatedAt,
      ];
}

const Object _sentinel = Object();
