/// Centralised constant values used across the TaskFlow Mini application.
class AppConstants {
  const AppConstants._();

  static const String appName = 'TaskFlow Mini';
  static const String appTagline = 'Plan clearly. Work smarter.';
  static const String appVersion = '1.0.0';

  // Hive box names.
  static const String projectsBoxName = 'projects_box';
  static const String tasksBoxName = 'tasks_box';
  static const String subtasksBoxName = 'subtasks_box';
  static const String staffBoxName = 'staff_box';
  static const String settingsBoxName = 'settings_box';

  // Settings keys.
  static const String themeModeKey = 'theme_mode';
  static const String currentUserIdKey = 'current_user_id';
  static const String seedInsertedKey = 'seed_inserted';

  // Simulated network latency bounds, in milliseconds.
  static const int minLatencyMs = 500;
  static const int maxLatencyMs = 800;
  static const int defaultLatencyMs = 650;

  static const Duration splashMinDuration = Duration(milliseconds: 1600);
}
