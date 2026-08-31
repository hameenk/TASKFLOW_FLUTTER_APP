import 'package:flutter/material.dart';

import '../../domain/entities/staff.dart';

/// Displays a compact, overlapping stack of assignee initials, with an
/// overflow "+N" badge when there are more than [maxVisible] assignees.
class AssigneeAvatarStack extends StatelessWidget {
  const AssigneeAvatarStack({
    required this.staff,
    super.key,
    this.maxVisible = 3,
    this.size = 28,
  });

  final List<Staff> staff;
  final int maxVisible;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (staff.isEmpty) {
      return Text(
        'Unassigned',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
    }

    final List<Staff> visible = staff.take(maxVisible).toList();
    final int overflow = staff.length - visible.length;
    final int slotCount = visible.length + (overflow > 0 ? 1 : 0);
    // Explicit width so this widget reports a real size to its parent
    // (e.g. a `Row`) instead of collapsing under unbounded constraints,
    // since every child below is `Positioned`.
    final double width = size + ((slotCount - 1).clamp(0, slotCount) * (size * 0.7));

    return Semantics(
      label: 'Assigned to ${staff.map((Staff s) => s.name).join(', ')}',
      child: SizedBox(
        width: width,
        height: size,
        child: Stack(
          children: <Widget>[
            for (int i = 0; i < visible.length; i++)
              Positioned(
                left: i * (size * 0.7),
                child: _Avatar(initials: visible[i].avatarInitials, size: size),
              ),
            if (overflow > 0)
              Positioned(
                left: visible.length * (size * 0.7),
                child: _Avatar(initials: '+$overflow', size: size, isOverflow: true),
              ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.size, this.isOverflow = false});

  final String initials;
  final double size;
  final bool isOverflow;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOverflow ? scheme.surfaceContainerHighest : scheme.primary.withValues(alpha: 0.15),
        border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: isOverflow ? scheme.onSurfaceVariant : scheme.primary,
        ),
      ),
    );
  }
}
