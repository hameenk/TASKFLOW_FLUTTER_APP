import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/local/hive_service.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/repositories/staff_repository.dart';

/// Tracks which seeded [Staff] member is "logged in" for the purposes of
/// demonstrating admin vs staff permissions. There is no real
/// authentication — this is a simple local selector.
class CurrentUserCubit extends Cubit<Staff?> {
  CurrentUserCubit(this._hiveService, this._staffRepository) : super(null) {
    // Only attempt to load immediately if Hive has already finished
    // initializing. If this cubit is constructed while the splash screen
    // is still opening boxes, [reloadFromStorage] (called by the splash
    // screen once init completes) picks this up instead — touching
    // `settingsBox` any earlier would throw, since it is a `late` field.
    if (_hiveService.isReady) {
      _loadCurrentUser();
    }
  }

  final HiveService _hiveService;
  final StaffRepository _staffRepository;

  Future<void> _loadCurrentUser() async {
    final String? storedId =
        _hiveService.settingsBox.get(AppConstants.currentUserIdKey) as String?;
    final List<Staff> all = await _staffRepository.fetchStaff();
    if (all.isEmpty) return;
    final Staff selected = all.firstWhere(
      (Staff s) => s.id == storedId,
      orElse: () => all.first,
    );
    emit(selected);
  }

  /// Re-loads the current user from storage. Safe to call multiple times;
  /// called by the splash screen once Hive has finished initializing.
  Future<void> reloadFromStorage() async {
    if (!_hiveService.isReady) return;
    await _loadCurrentUser();
  }

  Future<void> selectUser(Staff staff) async {
    emit(staff);
    await _hiveService.settingsBox.put(AppConstants.currentUserIdKey, staff.id);
  }

  Future<void> logout() async {
    emit(null);
    await _hiveService.settingsBox.delete(AppConstants.currentUserIdKey);
  }

  bool get isAdmin => state?.isAdmin ?? false;
}
