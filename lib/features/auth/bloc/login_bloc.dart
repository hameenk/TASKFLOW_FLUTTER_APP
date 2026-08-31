import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/staff.dart';
import '../../../domain/repositories/staff_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => <Object?>[];
}

class LoginStaffRequested extends LoginEvent {
  const LoginStaffRequested();
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum LoginStatus { initial, loading, loaded, failure }

class LoginState extends Equatable {
  const LoginState({
    this.status = LoginStatus.initial,
    this.staffList = const <Staff>[],
  });

  final LoginStatus status;
  final List<Staff> staffList;

  LoginState copyWith({
    LoginStatus? status,
    List<Staff>? staffList,
  }) {
    return LoginState(
      status: status ?? this.status,
      staffList: staffList ?? this.staffList,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, staffList];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._staffRepository) : super(const LoginState()) {
    on<LoginStaffRequested>(_onLoginStaffRequested);
  }

  final StaffRepository _staffRepository;

  Future<void> _onLoginStaffRequested(
    LoginStaffRequested event,
    Emitter<LoginState> emit,
  ) async {
    emit(state.copyWith(status: LoginStatus.loading));
    try {
      final List<Staff> staffList = await _staffRepository.fetchStaff();
      emit(state.copyWith(
        status: LoginStatus.loaded,
        staffList: staffList,
      ));
    } catch (_) {
      emit(state.copyWith(status: LoginStatus.failure));
    }
  }
}
