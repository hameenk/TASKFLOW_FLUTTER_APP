import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/subtask.dart';
import '../../domain/entities/task_item.dart';
import 'seed_data.dart';

/// Thin wrapper around Hive initialization and box access.
///
/// Entities are stored as plain `Map<String, dynamic>` values (keyed by
/// entity id) rather than generated `HiveObject` subclasses. Hive natively
/// supports primitive/collection types, so this keeps the app free of
/// `build_runner` code generation while still giving each repository a
/// simple, typed box to work with.
class HiveService {
  HiveService._();

  static final HiveService instance = HiveService._();

  late Box<Map<dynamic, dynamic>> projectsBox;
  late Box<Map<dynamic, dynamic>> tasksBox;
  late Box<Map<dynamic, dynamic>> subtasksBox;
  late Box<Map<dynamic, dynamic>> staffBox;
  late Box<dynamic> settingsBox;

  bool _initialized = false;

  /// Whether [init] has completed and the boxes below are safe to access.
  /// Widgets/BLoCs constructed before the splash screen finishes must
  /// check this before touching any box, since the fields are `late` and
  /// otherwise throw if accessed too early.
  bool get isReady => _initialized;

  /// Initializes Hive, opens every box the app needs, and inserts seed data
  /// exactly once (only when the database is empty).
  Future<void> init() async {
    if (_initialized) return;

    await Hive.initFlutter();

    projectsBox = await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.projectsBoxName);
    tasksBox = await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.tasksBoxName);
    subtasksBox = await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.subtasksBoxName);
    staffBox = await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.staffBoxName);
    settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBoxName);

    await _seedIfEmpty();

    _initialized = true;
  }

  Future<void> _seedIfEmpty() async {
    final bool alreadySeeded = settingsBox.get(AppConstants.seedInsertedKey, defaultValue: false)
        as bool;
    if (alreadySeeded && staffBox.isNotEmpty) return;

    final SeedBundle seed = SeedData.generate();

    for (final Staff staff in seed.staff) {
      await staffBox.put(staff.id, staff.toMap());
    }
    for (final Project project in seed.projects) {
      await projectsBox.put(project.id, project.toMap());
    }
    for (final TaskItem task in seed.tasks) {
      await tasksBox.put(task.id, task.toMap());
    }
    for (final Subtask subtask in seed.subtasks) {
      await subtasksBox.put(subtask.id, subtask.toMap());
    }

    await settingsBox.put(AppConstants.seedInsertedKey, true);
    await settingsBox.put(AppConstants.currentUserIdKey, seed.staff.first.id);
  }

  /// Wipes all data and re-inserts fresh seed data. Used by the
  /// "Reset demo data" action in Settings.
  Future<void> resetDemoData() async {
    await projectsBox.clear();
    await tasksBox.clear();
    await subtasksBox.clear();
    await staffBox.clear();
    await settingsBox.delete(AppConstants.seedInsertedKey);
    await _seedIfEmpty();
  }
}
