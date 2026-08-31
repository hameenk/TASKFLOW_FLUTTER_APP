import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/repositories/project_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class ProjectEvent extends Equatable {
  const ProjectEvent();

  @override
  List<Object?> get props => <Object?>[];
}

class ProjectsRequested extends ProjectEvent {
  const ProjectsRequested();
}

class ProjectsRefreshed extends ProjectEvent {
  const ProjectsRefreshed();
}

class ArchivedProjectsToggled extends ProjectEvent {
  const ArchivedProjectsToggled();
}

class ProjectCreated extends ProjectEvent {
  const ProjectCreated(this.project);

  final Project project;

  @override
  List<Object?> get props => <Object?>[project];
}

class ProjectUpdated extends ProjectEvent {
  const ProjectUpdated(this.project);

  final Project project;

  @override
  List<Object?> get props => <Object?>[project];
}

class ProjectArchived extends ProjectEvent {
  const ProjectArchived(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => <Object?>[projectId];
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class ProjectState extends Equatable {
  const ProjectState();

  @override
  List<Object?> get props => <Object?>[];
}

class ProjectInitial extends ProjectState {
  const ProjectInitial();
}

class ProjectLoading extends ProjectState {
  const ProjectLoading();
}

class ProjectSuccess extends ProjectState {
  const ProjectSuccess({required this.projects, this.showArchived = false, this.isMutating = false});

  final List<Project> projects;
  final bool showArchived;

  /// True while a create/update/archive operation is in flight, so the UI
  /// can show inline submission spinners without leaving the success
  /// state (and therefore without losing the current list).
  final bool isMutating;

  ProjectSuccess copyWith({List<Project>? projects, bool? showArchived, bool? isMutating}) {
    return ProjectSuccess(
      projects: projects ?? this.projects,
      showArchived: showArchived ?? this.showArchived,
      isMutating: isMutating ?? this.isMutating,
    );
  }

  @override
  List<Object?> get props => <Object?>[projects, showArchived, isMutating];
}

class ProjectEmpty extends ProjectState {
  const ProjectEmpty({this.showArchived = false});

  final bool showArchived;

  @override
  List<Object?> get props => <Object?>[showArchived];
}

class ProjectFailure extends ProjectState {
  const ProjectFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class ProjectBloc extends Bloc<ProjectEvent, ProjectState> {
  ProjectBloc(this._repository) : super(const ProjectInitial()) {
    on<ProjectsRequested>(_onRequested);
    on<ProjectsRefreshed>(_onRequested);
    on<ArchivedProjectsToggled>(_onArchivedToggled);
    on<ProjectCreated>(_onCreated);
    on<ProjectUpdated>(_onUpdated);
    on<ProjectArchived>(_onArchived);
  }

  final ProjectRepository _repository;

  bool get _currentShowArchived {
    final ProjectState s = state;
    if (s is ProjectSuccess) return s.showArchived;
    if (s is ProjectEmpty) return s.showArchived;
    return false;
  }

  Future<void> _load(Emitter<ProjectState> emit, {required bool showArchived}) async {
    try {
      final List<Project> projects =
          await _repository.fetchProjects(includeArchived: showArchived);
      if (projects.isEmpty) {
        emit(ProjectEmpty(showArchived: showArchived));
      } else {
        emit(ProjectSuccess(projects: projects, showArchived: showArchived));
      }
    } on RepositoryException catch (e) {
      emit(ProjectFailure(e.failure.message));
    } catch (_) {
      emit(const ProjectFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onRequested(ProjectEvent event, Emitter<ProjectState> emit) async {
    emit(const ProjectLoading());
    await _load(emit, showArchived: _currentShowArchived);
  }

  Future<void> _onArchivedToggled(ArchivedProjectsToggled event, Emitter<ProjectState> emit) async {
    emit(const ProjectLoading());
    await _load(emit, showArchived: !_currentShowArchived);
  }

  Future<void> _onCreated(ProjectCreated event, Emitter<ProjectState> emit) async {
    final ProjectState previous = state;
    if (previous is ProjectSuccess) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.createProject(event.project);
      await _load(emit, showArchived: _currentShowArchived);
    } on RepositoryException catch (e) {
      emit(ProjectFailure(e.failure.message));
    } catch (_) {
      emit(const ProjectFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onUpdated(ProjectUpdated event, Emitter<ProjectState> emit) async {
    final ProjectState previous = state;
    if (previous is ProjectSuccess) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.updateProject(event.project);
      await _load(emit, showArchived: _currentShowArchived);
    } on RepositoryException catch (e) {
      emit(ProjectFailure(e.failure.message));
    } catch (_) {
      emit(const ProjectFailure('Something went wrong. Please try again.'));
    }
  }

  Future<void> _onArchived(ProjectArchived event, Emitter<ProjectState> emit) async {
    final ProjectState previous = state;
    if (previous is ProjectSuccess) emit(previous.copyWith(isMutating: true));
    try {
      await _repository.archiveProject(event.projectId);
      await _load(emit, showArchived: _currentShowArchived);
    } on RepositoryException catch (e) {
      emit(ProjectFailure(e.failure.message));
    } catch (_) {
      emit(const ProjectFailure('Something went wrong. Please try again.'));
    }
  }
}
