import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/project_report.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../bloc/report_bloc.dart';
import '../widgets/metric_tile.dart';
import '../widgets/report_chart.dart';

class ProjectReportPage extends StatefulWidget {
  const ProjectReportPage({required this.projectId, super.key});

  final String projectId;

  @override
  State<ProjectReportPage> createState() => _ProjectReportPageState();
}

class _ProjectReportPageState extends State<ProjectReportPage> {
  List<Staff> _staff = <Staff>[];

  @override
  void initState() {
    super.initState();
    context.read<ReportBloc>().add(ProjectReportRequested(widget.projectId));
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    final List<Staff> staff = await context.read<StaffRepository>().fetchStaff();
    if (!mounted) return;
    setState(() => _staff = staff);
  }

  String _staffName(String id) {
    final Staff? match = _staff.where((Staff s) => s.id == id).firstOrNull;
    return match?.name ?? 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Project Report')),
      body: BlocBuilder<ReportBloc, ReportState>(
        builder: (BuildContext context, ReportState state) {
          if (state is ReportLoading || state is ReportInitial) {
            return const SkeletonList(count: 3, itemHeight: 120);
          }
          if (state is ReportFailure) {
            return ErrorState(
              message: state.message,
              onRetry: () =>
                  context.read<ReportBloc>().add(ProjectReportRequested(widget.projectId)),
            );
          }
          if (state is ReportEmpty) {
            return const EmptyState(
              title: 'No report data yet',
              message: 'Add tasks to this project to see a status report.',
              icon: Icons.insights_outlined,
            );
          }

          final ProjectReport report = (state as ReportSuccess).report;

          return RefreshIndicator(
            onRefresh: () async =>
                context.read<ReportBloc>().add(ProjectReportRefreshed(widget.projectId)),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: <Widget>[
                    MetricTile(label: 'Total Tasks', value: '${report.totalTasks}', icon: Icons.list_alt),
                    MetricTile(
                      label: 'Done',
                      value: '${report.doneTasks}',
                      color: const Color(0xFF22C55E),
                      icon: Icons.check_circle_outline,
                    ),
                    MetricTile(
                      label: 'In Progress',
                      value: '${report.inProgressTasks}',
                      color: const Color(0xFF0EA5E9),
                      icon: Icons.timelapse,
                    ),
                    MetricTile(
                      label: 'Blocked',
                      value: '${report.blockedTasks}',
                      color: const Color(0xFFEF4444),
                      icon: Icons.block,
                    ),
                    MetricTile(
                      label: 'Overdue',
                      value: '${report.overdueTasks}',
                      color: const Color(0xFFDC2626),
                      icon: Icons.warning_amber_rounded,
                    ),
                    MetricTile(
                      label: 'Completion',
                      value: '${report.completionPercentage.toStringAsFixed(0)}%',
                      icon: Icons.donut_large,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ReportChart(tasksByStatus: report.tasksByStatus),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Open tasks by assignee',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        if (report.openTasksByAssignee.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'No open tasks are currently assigned.',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          )
                        else
                          Table(
                            columnWidths: const <int, TableColumnWidth>{
                              0: FlexColumnWidth(),
                              1: IntrinsicColumnWidth(),
                            },
                            children: <TableRow>[
                              TableRow(
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Text('Staff', style: Theme.of(context).textTheme.labelLarge),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Text('Open tasks', style: Theme.of(context).textTheme.labelLarge),
                                  ),
                                ],
                              ),
                              for (final MapEntry<String, int> entry
                                  in report.openTasksByAssignee.entries)
                                TableRow(
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text(_staffName(entry.key)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
