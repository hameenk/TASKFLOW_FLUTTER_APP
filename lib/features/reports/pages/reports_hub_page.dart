import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/repositories/project_repository.dart';

/// Lets the user pick which project's report to view. The detailed six
/// metric-tile report itself lives at `/projects/:projectId/report`.
class ReportsHubPage extends StatefulWidget {
  const ReportsHubPage({super.key});

  @override
  State<ReportsHubPage> createState() => _ReportsHubPageState();
}

class _ReportsHubPageState extends State<ReportsHubPage> {
  bool _loading = true;
  bool _error = false;
  List<Project> _projects = <Project>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final List<Project> projects = await context.read<ProjectRepository>().fetchProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const SkeletonList();
    if (_error) return ErrorState(message: "Couldn't load projects.", onRetry: _load);
    if (_projects.isEmpty) {
      return const EmptyState(
        title: 'No projects yet',
        message: 'Create a project to see its status report here.',
        icon: Icons.insights_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _projects.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) {
          final Project project = _projects[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(project.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                project.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/projects/${project.id}/report'),
            ),
          );
        },
      ),
    );
  }
}
