import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../domain/entities/project_report.dart';
import '../../../domain/repositories/report_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class ReportEvent extends Equatable {
  const ReportEvent();

  @override
  List<Object?> get props => <Object?>[];
}

class ProjectReportRequested extends ReportEvent {
  const ProjectReportRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => <Object?>[projectId];
}

class ProjectReportRefreshed extends ReportEvent {
  const ProjectReportRefreshed(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => <Object?>[projectId];
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class ReportState extends Equatable {
  const ReportState();

  @override
  List<Object?> get props => <Object?>[];
}

class ReportInitial extends ReportState {
  const ReportInitial();
}

class ReportLoading extends ReportState {
  const ReportLoading();
}

class ReportSuccess extends ReportState {
  const ReportSuccess(this.report);

  final ProjectReport report;

  @override
  List<Object?> get props => <Object?>[report];
}

class ReportEmpty extends ReportState {
  const ReportEmpty();
}

class ReportFailure extends ReportState {
  const ReportFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class ReportBloc extends Bloc<ReportEvent, ReportState> {
  ReportBloc(this._repository) : super(const ReportInitial()) {
    on<ProjectReportRequested>(_onRequested);
    on<ProjectReportRefreshed>(_onRequested);
  }

  final ReportRepository _repository;

  Future<void> _onRequested(ReportEvent event, Emitter<ReportState> emit) async {
    final String projectId = event is ProjectReportRequested
        ? event.projectId
        : (event as ProjectReportRefreshed).projectId;
    emit(const ReportLoading());
    try {
      final ProjectReport report = await _repository.projectStatus(projectId);
      if (report.totalTasks == 0) {
        emit(const ReportEmpty());
      } else {
        emit(ReportSuccess(report));
      }
    } on RepositoryException catch (e) {
      emit(ReportFailure(e.failure.message));
    } catch (_) {
      emit(const ReportFailure('Something went wrong. Please try again.'));
    }
  }
}
