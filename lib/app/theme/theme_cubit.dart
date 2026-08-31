import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../data/local/hive_service.dart';

/// Holds the user's chosen [ThemeMode] and persists it to Hive so it
/// survives app restarts.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._hiveService) : super(_readInitial(_hiveService));

  final HiveService _hiveService;

  static ThemeMode _readInitial(HiveService hiveService) {
    // `HiveService` may not have finished initializing yet if this cubit
    // is constructed while the splash screen is still opening boxes —
    // fall back to system default and let [reloadFromStorage] pick up the
    // persisted value once Hive is ready.
    if (!hiveService.isReady) return ThemeMode.system;
    final String? stored =
        hiveService.settingsBox.get(AppConstants.themeModeKey) as String?;
    return _fromName(stored);
  }

  /// Re-reads the persisted theme preference. Called by the splash screen
  /// once Hive has finished initializing, in case this cubit was
  /// constructed before that completed.
  void reloadFromStorage() {
    if (!_hiveService.isReady) return;
    emit(_readInitial(_hiveService));
  }

  static ThemeMode _fromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> changeTheme(ThemeMode mode) async {
    emit(mode);
    await _hiveService.settingsBox.put(AppConstants.themeModeKey, mode.name);
  }
}
