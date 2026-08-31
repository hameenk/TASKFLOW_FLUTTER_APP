import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../local/hive_service.dart';

class HiveProjectRepository implements ProjectRepository {
  HiveProjectRepository(this._hiveService);

  final HiveService _hiveService;

  Future<void> _simulateLatency() {
    return Future<void>.delayed(const Duration(milliseconds: AppConstants.defaultLatencyMs));
  }

  @override
  Future<List<Project>> fetchProjects({bool includeArchived = false}) async {
    await _simulateLatency();
    try {
      final List<Project> all =
          _hiveService.projectsBox.values.map(Project.fromMap).toList();
      final List<Project> filtered =
          includeArchived ? all : all.where((Project p) => !p.archived).toList();
      filtered.sort((Project a, Project b) => b.createdAt.compareTo(a.createdAt));
      return filtered;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't load projects."));
    }
  }

  @override
  Future<Project> createProject(Project project) async {
    await _simulateLatency();
    try {
      await _hiveService.projectsBox.put(project.id, project.toMap());
      return project;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't create the project."));
    }
  }

  @override
  Future<Project> updateProject(Project project) async {
    await _simulateLatency();
    if (!_hiveService.projectsBox.containsKey(project.id)) {
      throw RepositoryException(const NotFoundFailure('Project not found.'));
    }
    try {
      await _hiveService.projectsBox.put(project.id, project.toMap());
      return project;
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't update the project."));
    }
  }

  @override
  Future<void> archiveProject(String projectId) async {
    await _simulateLatency();
    final Map<dynamic, dynamic>? map = _hiveService.projectsBox.get(projectId);
    if (map == null) {
      throw RepositoryException(const NotFoundFailure('Project not found.'));
    }
    try {
      final Project archived = Project.fromMap(map).copyWith(archived: true);
      await _hiveService.projectsBox.put(projectId, archived.toMap());
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't archive the project."));
    }
  }
}
