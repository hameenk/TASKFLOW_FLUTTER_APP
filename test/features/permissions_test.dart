import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/domain/entities/staff.dart';

void main() {
  group('Staff permissions', () {
    const Staff admin = Staff(
      id: 'staff-hameen',
      name: 'Mohammed Hameen',
      email: 'hameen@taskflow.dev',
      avatarInitials: 'MH',
      role: StaffRole.admin,
    );

    const Staff staffMember = Staff(
      id: 'staff-rahul',
      name: 'Rahul',
      email: 'rahul@taskflow.dev',
      avatarInitials: 'RA',
      role: StaffRole.staff,
    );

    test('admin.isAdmin is true', () {
      expect(admin.isAdmin, isTrue);
    });

    test('staff.isAdmin is false', () {
      expect(staffMember.isAdmin, isFalse);
    });

    test('StaffRole.fromName round-trips through Staff.toMap/fromMap', () {
      final Map<String, dynamic> map = admin.toMap();
      final Staff restored = Staff.fromMap(map);
      expect(restored.role, StaffRole.admin);
      expect(restored.isAdmin, isTrue);
    });

    test('StaffRole.fromName defaults to staff for an unrecognised value', () {
      expect(StaffRole.fromName('unknown'), StaffRole.staff);
    });

    test('role labels are human readable', () {
      expect(StaffRole.admin.label, 'Admin');
      expect(StaffRole.staff.label, 'Staff');
    });
  });
}
