import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/failures.dart';
import 'package:taskflow/domain/entities/project.dart';
import 'package:taskflow/domain/repositories/project_repository.dart';
import 'package:taskflow/features/projects/bloc/project_bloc.dart';

class MockProjectRepository extends Mock implements ProjectRepository {}

void main() {
  late MockProjectRepository repository;

  final Project project = Project(
    id: 'p1',
    name: 'Test Project',
    description: 'desc',
    createdAt: DateTime(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(project);
  });

  setUp(() {
    repository = MockProjectRepository();
  });

  blocTest<ProjectBloc, ProjectState>(
    'emits [Loading, Success] when fetchProjects returns projects',
    build: () {
      when(() => repository.fetchProjects(includeArchived: any(named: 'includeArchived')))
          .thenAnswer((_) async => <Project>[project]);
      return ProjectBloc(repository);
    },
    act: (ProjectBloc bloc) => bloc.add(const ProjectsRequested()),
    expect: () => <Matcher>[
      isA<ProjectLoading>(),
      isA<ProjectSuccess>().having((ProjectSuccess s) => s.projects, 'projects', <Project>[project]),
    ],
  );

  blocTest<ProjectBloc, ProjectState>(
    'emits [Loading, Empty] when fetchProjects returns nothing',
    build: () {
      when(() => repository.fetchProjects(includeArchived: any(named: 'includeArchived')))
          .thenAnswer((_) async => <Project>[]);
      return ProjectBloc(repository);
    },
    act: (ProjectBloc bloc) => bloc.add(const ProjectsRequested()),
    expect: () => <Matcher>[isA<ProjectLoading>(), isA<ProjectEmpty>()],
  );

  blocTest<ProjectBloc, ProjectState>(
    'emits [Loading, Failure] when the repository throws',
    build: () {
      when(() => repository.fetchProjects(includeArchived: any(named: 'includeArchived')))
          .thenThrow(RepositoryException(const StorageFailure('boom')));
      return ProjectBloc(repository);
    },
    act: (ProjectBloc bloc) => bloc.add(const ProjectsRequested()),
    expect: () => <Matcher>[
      isA<ProjectLoading>(),
      isA<ProjectFailure>().having((ProjectFailure f) => f.message, 'message', 'boom'),
    ],
  );

  blocTest<ProjectBloc, ProjectState>(
    'creating a project calls the repository then reloads the list',
    setUp: () {
      when(() => repository.fetchProjects(includeArchived: any(named: 'includeArchived')))
          .thenAnswer((_) async => <Project>[project]);
      when(() => repository.createProject(any())).thenAnswer((_) async => project);
    },
    build: () => ProjectBloc(repository),
    act: (ProjectBloc bloc) => bloc.add(ProjectCreated(project)),
    verify: (_) {
      verify(() => repository.createProject(project)).called(1);
    },
    expect: () => <Matcher>[isA<ProjectSuccess>()],
  );

  blocTest<ProjectBloc, ProjectState>(
    'archiving a project calls the repository then reloads the list',
    setUp: () {
      when(() => repository.fetchProjects(includeArchived: any(named: 'includeArchived')))
          .thenAnswer((_) async => <Project>[]);
      when(() => repository.archiveProject(any())).thenAnswer((_) async {});
    },
    build: () => ProjectBloc(repository),
    act: (ProjectBloc bloc) => bloc.add(const ProjectArchived('p1')),
    verify: (_) {
      verify(() => repository.archiveProject('p1')).called(1);
    },
    expect: () => <Matcher>[isA<ProjectEmpty>()],
  );

  blocTest<ProjectBloc, ProjectState>(
    'toggling archived visibility re-fetches with includeArchived flipped',
    seed: () => ProjectSuccess(projects: <Project>[project]),
    setUp: () {
      when(() => repository.fetchProjects(includeArchived: true))
          .thenAnswer((_) async => <Project>[project]);
    },
    build: () => ProjectBloc(repository),
    act: (ProjectBloc bloc) => bloc.add(const ArchivedProjectsToggled()),
    expect: () => <Matcher>[
      isA<ProjectLoading>(),
      isA<ProjectSuccess>().having((ProjectSuccess s) => s.showArchived, 'showArchived', isTrue),
    ],
  );
}
