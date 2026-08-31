import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:taskflow/core/errors/failures.dart';
import 'package:taskflow/data/local/hive_service.dart';
import 'package:taskflow/data/repositories/hive_project_repository.dart';
import 'package:taskflow/domain/entities/project.dart';

/// These tests exercise the real Hive-backed repository (not a mock) by
/// pointing Hive at a temporary directory, so persistence behaviour is
/// verified end to end without going through the Flutter-specific
/// `HiveService.init()` bootstrap (which needs `path_provider`).
void main() {
  late Directory tempDir;
  late HiveProjectRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('taskflow_test_');
    Hive.init(tempDir.path);
    HiveService.instance.projectsBox =
        await Hive.openBox<Map<dynamic, dynamic>>('projects_box_test_${tempDir.path.hashCode}');
    repository = HiveProjectRepository(HiveService.instance);
  });

  tearDown(() async {
    await HiveService.instance.projectsBox.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  Project buildProject({String id = 'p1', bool archived = false}) {
    return Project(
      id: id,
      name: 'Test Project',
      description: 'A project for testing',
      archived: archived,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  test('createProject persists the project and fetchProjects returns it', () async {
    final Project project = buildProject();
    await repository.createProject(project);

    final List<Project> all = await repository.fetchProjects();

    expect(all, hasLength(1));
    expect(all.single.id, project.id);
    expect(all.single.name, project.name);
  });

  test('fetchProjects excludes archived projects by default', () async {
    await repository.createProject(buildProject(id: 'active', archived: false));
    await repository.createProject(buildProject(id: 'archived', archived: true));

    final List<Project> active = await repository.fetchProjects();
    final List<Project> withArchived = await repository.fetchProjects(includeArchived: true);

    expect(active.map((Project p) => p.id), <String>['active']);
    expect(withArchived.map((Project p) => p.id).toSet(), <String>{'active', 'archived'});
  });

  test('updateProject overwrites the stored value', () async {
    final Project project = buildProject();
    await repository.createProject(project);

    final Project updated = project.copyWith(name: 'Renamed');
    await repository.updateProject(updated);

    final List<Project> all = await repository.fetchProjects();
    expect(all.single.name, 'Renamed');
  });

  test('updateProject throws NotFoundFailure for an unknown project', () async {
    expect(
      () => repository.updateProject(buildProject(id: 'missing')),
      throwsA(
        isA<RepositoryException>().having(
          (RepositoryException e) => e.failure,
          'failure',
          isA<NotFoundFailure>(),
        ),
      ),
    );
  });

  test('archiveProject marks the project archived', () async {
    final Project project = buildProject();
    await repository.createProject(project);

    await repository.archiveProject(project.id);

    final List<Project> withArchived = await repository.fetchProjects(includeArchived: true);
    expect(withArchived.single.archived, isTrue);
  });
}
