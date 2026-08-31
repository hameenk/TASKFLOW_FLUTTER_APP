import '../entities/staff.dart';

/// Supporting repository for reading the fixed, seeded staff directory.
/// Not part of the assignment's mandatory list of three repositories, but
/// required so task-assignment and role-switching UI has a real data
/// source instead of reaching into Hive directly.
abstract interface class StaffRepository {
  Future<List<Staff>> fetchStaff();

  Future<Staff?> fetchStaffById(String staffId);

  Future<void> saveStaff(Staff staff);

  Future<void> deleteStaff(String staffId);
}

