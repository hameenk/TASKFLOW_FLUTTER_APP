import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/entities/task_item.dart';

/// An accessible donut chart summarising tasks by status. Every segment is
/// paired with a text legend row (label + count) so colour is never the
/// only way to read the data.
class ReportChart extends StatelessWidget {
  const ReportChart({required this.tasksByStatus, super.key});

  final Map<TaskStatus, int> tasksByStatus;

  @override
  Widget build(BuildContext context) {
    final int total = tasksByStatus.values.fold(0, (int a, int b) => a + b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Tasks by status',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Semantics(
                  label: 'Donut chart of $total total tasks by status',
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: CustomPaint(
                      painter: _DonutPainter(tasksByStatus: tasksByStatus, total: total),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '$total',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'tasks',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final TaskStatus status in TaskStatus.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: AppColors.statusColor(status),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(status.label, style: Theme.of(context).textTheme.bodySmall),
                              ),
                              Text(
                                '${tasksByStatus[status] ?? 0}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.tasksByStatus, required this.total});

  final Map<TaskStatus, int> tasksByStatus;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    const double strokeWidth = 16;
    double startAngle = -90 * (3.14159265 / 180);

    if (total == 0) {
      final Paint emptyPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect.deflate(strokeWidth / 2), 0, 6.28318, false, emptyPaint);
      return;
    }

    for (final TaskStatus status in TaskStatus.values) {
      final int count = tasksByStatus[status] ?? 0;
      if (count == 0) continue;
      final double sweep = (count / total) * 6.28318530718;
      final Paint paint = Paint()
        ..color = AppColors.statusColor(status)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect.deflate(strokeWidth / 2), startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.tasksByStatus != tasksByStatus || oldDelegate.total != total;
}
