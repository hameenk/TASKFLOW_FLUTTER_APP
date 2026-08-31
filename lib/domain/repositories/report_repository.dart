import '../entities/project_report.dart';

abstract interface class ReportRepository {
  Future<ProjectReport> projectStatus(String projectId);
}
