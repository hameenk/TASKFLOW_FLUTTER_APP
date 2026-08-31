import 'package:flutter/material.dart';

import '../../domain/entities/task_item.dart';

/// The mandatory TaskFlow Mini colour system. All colours used across the
/// app should be sourced from here rather than hard-coded inline.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF0EA5E9);
  static const Color primaryDark = Color(0xFF0284C7);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF151F32);

  static const Color primaryText = Color(0xFF0F172A);
  static const Color secondaryText = Color(0xFF64748B);

  static const Color statusTodo = Color(0xFF64748B);
  static const Color statusInProgress = Color(0xFF0EA5E9);
  static const Color statusBlocked = Color(0xFFEF4444);
  static const Color statusInReview = Color(0xFF8B5CF6);
  static const Color statusDone = Color(0xFF22C55E);

  static const Color priorityLow = Color(0xFF64748B);
  static const Color priorityMedium = Color(0xFFF59E0B);
  static const Color priorityHigh = Color(0xFFF97316);
  static const Color priorityCritical = Color(0xFFDC2626);

  static Color statusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return statusTodo;
      case TaskStatus.inProgress:
        return statusInProgress;
      case TaskStatus.blocked:
        return statusBlocked;
      case TaskStatus.inReview:
        return statusInReview;
      case TaskStatus.done:
        return statusDone;
    }
  }

  static Color priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return priorityLow;
      case TaskPriority.medium:
        return priorityMedium;
      case TaskPriority.high:
        return priorityHigh;
      case TaskPriority.critical:
        return priorityCritical;
    }
  }
}
