import '../../domain/entities/project.dart';
import '../../domain/entities/staff.dart';
import '../../domain/entities/subtask.dart';
import '../../domain/entities/task_item.dart';

/// Bundles every seeded entity together so [HiveService] can insert them
/// atomically on first launch.
class SeedBundle {
  const SeedBundle({
    required this.staff,
    required this.projects,
    required this.tasks,
    required this.subtasks,
  });

  final List<Staff> staff;
  final List<Project> projects;
  final List<TaskItem> tasks;
  final List<Subtask> subtasks;
}

/// Seeds only the default admin staff member on first launch.
/// Projects and tasks start empty — users create them from scratch.
class SeedData {
  const SeedData._();

  static SeedBundle generate() {
    // Only seed the default admin user; no demo projects or tasks.
    final List<Staff> staff = <Staff>[
      const Staff(
        id: 'staff-admin',
        name: 'Admin',
        email: 'admin@taskflow.dev',
        avatarInitials: 'AD',
        role: StaffRole.admin,
      ),
    ];

    return SeedBundle(
      staff: staff,
      projects: <Project>[],
      tasks: <TaskItem>[],
      subtasks: <Subtask>[],
    );
  }
}
