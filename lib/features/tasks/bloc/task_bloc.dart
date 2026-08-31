import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../domain/entities/task_item.dart';
import '../../../domain/repositories/task_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => <Object?>[];
}

class TasksRequested extends TaskEvent {
  const TasksRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => <Object?>[projectId];
}

class TasksRefreshed extends TaskEvent {
  const TasksRefreshed(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => <Object?>[projectId];
}

class TaskCreated extends TaskEvent {
  const TaskCreated(this.task);

  final TaskItem task;

  @override
  List<Object?> get props => <Object?>[task];
}

class TaskUpdated extends TaskEvent {
  const TaskUpdated(this.task);

  final TaskItem task;

  @override
  List<Object?> get props => <Object?>[task];
}

class TaskDeleted extends TaskEvent {
  const TaskDeleted(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => <Object?>[taskId];
}

class TaskStatusChanged extends TaskEvent {
  const TaskStatusChanged(this.taskId, this.status);

  final String taskId;
  final TaskStatus status;

  @override
  List<Object?> get props => <Object?>[taskId, status];
}

class TaskTimeSpentChanged extends TaskEvent {
  const TaskTimeSpentChanged(this.taskId, this.timeSpentHours);

  final String taskId;
  final double timeSpentHours;

  @override
  List<Object?> get props => <Object?>[taskId, timeSpentHours];
}

class TaskStaffAssigned extends TaskEvent {
  const TaskStaffAssigned(this.taskId, this.staffIds);

  final String taskId;
  final List<String> staffIds;

  @override
  List<Object?> get props => <Object?>[taskId, staffIds];
}

class TaskSearchChanged extends TaskEvent {
  const TaskSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

class TaskStatusFilterChanged extends TaskEvent {
  const TaskStatusFilterChanged(this.status);

  final TaskStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}

class TaskPriorityFilterChanged extends TaskEvent {
  const TaskPriorityFilterChanged(this.priority);

  final TaskPriority priority;

  @override
  List<Object?> get props => <Object?>[priority];
}

class TaskAssigneeFilterChanged extends TaskEvent {
  const TaskAssigneeFilterChanged(this.assigneeId);

  final String assigneeId;

  @override
  List<Object?> get props => <Object?>[assigneeId];
}

class TaskFiltersCleared extends TaskEvent {
  const TaskFiltersCleared();
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class TaskState extends Equatable {
  const TaskState();

  @override
  List<Object?> get props => <Object?>[];
}

class TaskInitial extends TaskState {
  const TaskInitial();
}

class TaskLoading extends TaskState {
  const TaskLoading();
}

class TaskFailure extends TaskState {
  const TaskFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Covers both the "loaded with tasks visible" and "loaded but filters
/// hide everything" / "project has zero tasks" cases — `visibleTasks` and
/// `allTasks` being empty is what distinguishes them, decided by the UI.
class TaskSuccess extends TaskState {
  const TaskSuccess({
    required this.allTasks,
    required this.visibleTasks,
    this.searchQuery = '',
    this.selectedStatuses = const <TaskStatus>{},
    this.selectedPriorities = const <TaskPriority>{},
    this.selectedAssigneeIds = const <String>{},
    this.isMutating = false,
  });

  final List<TaskItem> allTasks;
  final List<TaskItem> visibleTasks;
  final String searchQuery;
  final Set<TaskStatus> selectedStatuses;
  final Set<TaskPriority> selectedPriorities;
  final Set<String> selectedAssigneeIds;
  final bool isMutating;

  bool get hasActiveFilters =>
      searchQuery.isNotEmpty ||
      selectedStatuses.isNotEmpty ||
      selectedPriorities.isNotEmpty ||
      selectedAssigneeIds.isNotEmpty;

  int get activeFilterCount =>
      selectedStatuses.length + selectedPriorities.length + selectedAssigneeIds.length;

  TaskSuccess copyWith({
    List<TaskItem>? allTasks,
    List<TaskItem>? visibleTasks,
    String? searchQuery,
    Set<TaskStatus>? selectedStatuses,
    Set<TaskPriority>? selectedPriorities,
    Set<String>? selectedAssigneeIds,
    bool? isMutating,
  }) {
    return TaskSuccess(
      allTasks: allTasks ?? this.allTasks,
      visibleTasks: visibleTasks ?? this.visibleTasks,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedStatuses: selectedStatuses ?? this.selectedStatuses,
      selectedPriorities: selectedPriorities ?? this.selectedPriorities,
      selectedAssigneeIds: selectedAssigneeIds ?? this.selectedAssigneeIds,
      isMutating: isMutating ?? this.isMutating,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        allTasks,
        visibleTasks,
        searchQuery,
        selectedStatuses,
        selectedPriorities,
        selectedAssigneeIds,
        isMutating,
      ];
}

// ---------------------------------------------------------------------------
// Filtering — pure, deterministic, exposed statically so it can be unit
// tested in isolation from the bloc/repository.
// ---------------------------------------------------------------------------

class TaskFilterEngine {
  const TaskFilterEngine._();

  /// Always filters from [allTasks] (never from a previously filtered
  /// list) and applies filters in a fixed order: status, then priority,
  /// then assignee, then text search. Categories combine with AND logic;
  /// values within a category combine with OR logic.
  static List<TaskItem> apply({
    required List<TaskItem> allTasks,
    required Set<TaskStatus> statuses,
    required Set<TaskPriority> priorities,
    required Set<String> assigneeIds,
    required String query,
  }) {
    Iterable<TaskItem> result = allTasks;

    if (statuses.isNotEmpty) {
      result = result.where((TaskItem t) => statuses.contains(t.status));
    }

    if (priorities.isNotEmpty) {
      result = result.where((TaskItem t) => priorities.contains(t.priority));
    }

    if (assigneeIds.isNotEmpty) {
      result = result.where(
        (TaskItem t) => t.assigneeIds.any((String id) => assigneeIds.contains(id)),
      );
    }

    final String trimmedQuery = query.trim().toLowerCase();
    if (trimmedQuery.isNotEmpty) {
      result = result.where((TaskItem t) {
        final bool inTitle = t.title.toLowerCase().contains(trimmedQuery);
        final bool inDescription = t.description.toLowerCase().contains(trimmedQuery);
        final bool inLabels =
            t.labels.any((String label) => label.toLowerCase().contains(trimmedQuery));
        return inTitle || inDescription || inLabels;
      });
    }

    return result.toList();
  }
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  TaskBloc(this._repository) : super(const TaskInitial()) {
    on<TasksRequested>(_onRequested);
    on<TasksRefreshed>(_onRequested);
    on<TaskCreated>(_onCreated);
    on<TaskUpdated>(_onUpdated);
    on<TaskDeleted>(_onDeleted);
    on<TaskStatusChanged>(_onStatusChanged);
    on<TaskTimeSpentChanged>(_onTimeSpentChanged);
    on<TaskStaffAssigned>(_onStaffAssigned);
    on<TaskSearchChanged>(_onSearchChanged);
    on<TaskStatusFilterChanged>(_onStatusFilterChanged);
    on<TaskPriorityFilterChanged>(_onPriorityFilterChanged);
    on<TaskAssigneeFilterChanged>(_onAssigneeFilterChanged);
    on<TaskFiltersCleared>(_onFiltersCleared);
  }

  final TaskRepository _repository;
  String? _currentProjectId;

  TaskSuccess? get _currentSuccess => state is TaskSuccess ? state as TaskSuccess : null;

  void _applyFilters(Emitter<TaskState> emit, TaskSuccess base) {
    final List<TaskItem> visible = TaskFilterEngine.apply(
      allTasks: base.allTasks,
      statuses: base.selectedStatuses,
      priorities: base.selectedPriorities,
      assigneeIds: base.selectedAssigneeIds,
      query: base.searchQuery,
    );
    emit(base.copyWith(visibleTasks: visible));
  }

  Future<void> _onRequested(TaskEvent event, Emitter<TaskState> emit) async {
    final String projectId =
        event is TasksRequested ? event.projectId : (event as TasksRefreshed).projectId;
    _currentProjectId = projectId;
    emit(const TaskLoading());
    try {
      final List<TaskItem> tasks = await _repository.fetchTasks(projectId);
      final TaskSuccess success = TaskSuccess(allTasks: tasks, visibleTasks: tasks);
      emit(success);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _reloadPreservingFilters(Emitter<TaskState> emit) async {
    if (_currentProjectId == null) return;
    final TaskSuccess? previous = _currentSuccess;
    try {
      final List<TaskItem> tasks = await _repository.fetchTasks(_currentProjectId!);
      final TaskSuccess base = TaskSuccess(
        allTasks: tasks,
        visibleTasks: tasks,
        searchQuery: previous?.searchQuery ?? '',
        selectedStatuses: previous?.selectedStatuses ?? const <TaskStatus>{},
        selectedPriorities: previous?.selectedPriorities ?? const <TaskPriority>{},
        selectedAssigneeIds: previous?.selectedAssigneeIds ?? const <String>{},
      );
      _applyFilters(emit, base);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onCreated(TaskCreated event, Emitter<TaskState> emit) async {
    final TaskSuccess? previous = _currentSuccess;
    if (previous != null) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.createTask(event.task);
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onUpdated(TaskUpdated event, Emitter<TaskState> emit) async {
    final TaskSuccess? previous = _currentSuccess;
    if (previous != null) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.updateTask(event.task);
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onDeleted(TaskDeleted event, Emitter<TaskState> emit) async {
    final TaskSuccess? previous = _currentSuccess;
    if (previous != null) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.deleteTask(event.taskId);
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onStatusChanged(TaskStatusChanged event, Emitter<TaskState> emit) async {
    final TaskSuccess? previous = _currentSuccess;
    final TaskItem? existing = previous?.allTasks
        .where((TaskItem t) => t.id == event.taskId)
        .cast<TaskItem?>()
        .firstOrNull;
    if (existing == null) return;
    try {
      await _repository.updateTask(existing.copyWith(status: event.status));
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onTimeSpentChanged(TaskTimeSpentChanged event, Emitter<TaskState> emit) async {
    final TaskSuccess? previous = _currentSuccess;
    final TaskItem? existing = previous?.allTasks
        .where((TaskItem t) => t.id == event.taskId)
        .cast<TaskItem?>()
        .firstOrNull;
    if (existing == null) return;
    try {
      await _repository.updateTask(existing.copyWith(timeSpentHours: event.timeSpentHours));
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onStaffAssigned(TaskStaffAssigned event, Emitter<TaskState> emit) async {
    try {
      await _repository.assignStaff(event.taskId, event.staffIds);
      await _reloadPreservingFilters(emit);
    } on RepositoryException catch (e) {
      emit(TaskFailure(e.failure.message));
    } catch (_) {
      emit(const TaskFailure('Something went wrong. Please try again.'));
    }
  }

  void _onSearchChanged(TaskSearchChanged event, Emitter<TaskState> emit) {
    final TaskSuccess? current = _currentSuccess;
    if (current == null) return;
    _applyFilters(emit, current.copyWith(searchQuery: event.query));
  }

  void _onStatusFilterChanged(TaskStatusFilterChanged event, Emitter<TaskState> emit) {
    final TaskSuccess? current = _currentSuccess;
    if (current == null) return;
    final Set<TaskStatus> updated = Set<TaskStatus>.from(current.selectedStatuses);
    if (!updated.remove(event.status)) updated.add(event.status);
    _applyFilters(emit, current.copyWith(selectedStatuses: updated));
  }

  void _onPriorityFilterChanged(TaskPriorityFilterChanged event, Emitter<TaskState> emit) {
    final TaskSuccess? current = _currentSuccess;
    if (current == null) return;
    final Set<TaskPriority> updated = Set<TaskPriority>.from(current.selectedPriorities);
    if (!updated.remove(event.priority)) updated.add(event.priority);
    _applyFilters(emit, current.copyWith(selectedPriorities: updated));
  }

  void _onAssigneeFilterChanged(TaskAssigneeFilterChanged event, Emitter<TaskState> emit) {
    final TaskSuccess? current = _currentSuccess;
    if (current == null) return;
    final Set<String> updated = Set<String>.from(current.selectedAssigneeIds);
    if (!updated.remove(event.assigneeId)) updated.add(event.assigneeId);
    _applyFilters(emit, current.copyWith(selectedAssigneeIds: updated));
  }

  void _onFiltersCleared(TaskFiltersCleared event, Emitter<TaskState> emit) {
    final TaskSuccess? current = _currentSuccess;
    if (current == null) return;
    _applyFilters(
      emit,
      current.copyWith(
        searchQuery: '',
        selectedStatuses: const <TaskStatus>{},
        selectedPriorities: const <TaskPriority>{},
        selectedAssigneeIds: const <String>{},
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T?> {
  T? get firstOrNull => isEmpty ? null : first;
}
