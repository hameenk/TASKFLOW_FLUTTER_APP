import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/staff_repository.dart';
import '../local/hive_service.dart';

class HiveStaffRepository implements StaffRepository {
  HiveStaffRepository(this._hiveService);

  final HiveService _hiveService;

  Future<void> _simulateLatency() {
    return Future<void>.delayed(const Duration(milliseconds: AppConstants.defaultLatencyMs));
  }

  @override
  Future<List<Staff>> fetchStaff() async {
    await _simulateLatency();
    try {
      return _hiveService.staffBox.values.map(Staff.fromMap).toList()
        ..sort((Staff a, Staff b) => a.name.compareTo(b.name));
    } catch (_) {
      throw RepositoryException(const StorageFailure("Couldn't load staff."));
    }
  }

  @override
  Future<Staff?> fetchStaffById(String staffId) async {
    await _simulateLatency();
    final Map<dynamic, dynamic>? map = _hiveService.staffBox.get(staffId);
    if (map == null) return null;
    return Staff.fromMap(map);
  }

  @override
  Future<void> saveStaff(Staff staff) async {
    await _hiveService.staffBox.put(staff.id, staff.toMap());
  }

  @override
  Future<void> deleteStaff(String staffId) async {
    await _hiveService.staffBox.delete(staffId);
  }
}
