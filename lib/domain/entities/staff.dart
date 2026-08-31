import 'package:equatable/equatable.dart';

enum StaffRole {
  admin,
  staff;

  String get label => this == StaffRole.admin ? 'Admin' : 'Staff';

  static StaffRole fromName(String name) {
    return StaffRole.values.firstWhere(
      (StaffRole r) => r.name == name,
      orElse: () => StaffRole.staff,
    );
  }
}

class Staff extends Equatable {
  const Staff({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarInitials,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String avatarInitials;
  final StaffRole role;

  bool get isAdmin => role == StaffRole.admin;

  Staff copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarInitials,
    StaffRole? role,
  }) {
    return Staff(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      role: role ?? this.role,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
      'avatarInitials': avatarInitials,
      'role': role.name,
    };
  }

  factory Staff.fromMap(Map<dynamic, dynamic> map) {
    return Staff(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      avatarInitials: map['avatarInitials'] as String? ?? '',
      role: StaffRole.fromName(map['role'] as String? ?? 'staff'),
    );
  }

  @override
  List<Object?> get props => <Object?>[id, name, email, avatarInitials, role];
}
