import '../entities/project.dart';

/// Contract for reading and writing [Project] data. Implementations live
/// in the data layer; the domain layer only knows about this interface.
abstract interface class ProjectRepository {
  Future<List<Project>> fetchProjects({bool includeArchived = false});

  Future<Project> createProject(Project project);

  Future<Project> updateProject(Project project);

  Future<void> archiveProject(String projectId);
}
