import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/theme_cubit.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/theme_selector.dart';
import '../../../data/local/hive_service.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../cubit/current_user_cubit.dart';

const Uuid _uuid = Uuid();

// ─────────────────────────────────────────────────────────────────────────────
// Add / Edit Staff Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _AddStaffDialog extends StatefulWidget {
  const _AddStaffDialog({this.existing});

  final Staff? existing;

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late StaffRole _role;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _emailCtrl = TextEditingController(text: widget.existing?.email ?? '');
    _role = widget.existing?.role ?? StaffRole.staff;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final List<String> parts = name.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) return '??';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final Staff staff = Staff(
      id: widget.existing?.id ?? 'staff-${_uuid.v4()}',
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      avatarInitials: _initials(_nameCtrl.text.trim()),
      role: _role,
    );
    Navigator.of(context).pop(staff);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Staff Member' : 'Edit Staff Member'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (String? v) {
                if (v == null || v.trim().isEmpty) return 'Email is required';
                if (!v.contains('@')) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<StaffRole>(
              value: _role,
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              items: StaffRole.values
                  .map((StaffRole r) => DropdownMenuItem<StaffRole>(
                        value: r,
                        child: Text(r.label),
                      ))
                  .toList(),
              onChanged: (StaffRole? v) {
                if (v != null) setState(() => _role = v);
              },
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.existing == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings Page
// ─────────────────────────────────────────────────────────────────────────────

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  List<Staff> _staff = <Staff>[];
  bool _resetting = false;
  bool _staffLoading = false;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() => _staffLoading = true);
    final List<Staff> staff =
        await context.read<StaffRepository>().fetchStaff();
    if (!mounted) return;
    setState(() {
      _staff = staff;
      _staffLoading = false;
    });
  }

  Future<void> _handleLogout() async {
    await context.read<CurrentUserCubit>().logout();
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _addStaff() async {
    final Staff? result = await showDialog<Staff>(
      context: context,
      builder: (_) => const _AddStaffDialog(),
    );
    if (result == null || !mounted) return;
    await context.read<StaffRepository>().saveStaff(result);
    await _loadStaff();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.name} added.')),
    );
  }

  Future<void> _editStaff(Staff staff) async {
    final Staff? result = await showDialog<Staff>(
      context: context,
      builder: (_) => _AddStaffDialog(existing: staff),
    );
    if (result == null || !mounted) return;
    await context.read<StaffRepository>().saveStaff(result);
    await _loadStaff();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.name} updated.')),
    );
  }

  Future<void> _deleteStaff(Staff staff) async {
    final bool confirmed = await ConfirmationDialog.show(
      context,
      title: 'Remove staff member?',
      message: '${staff.name} will be removed from the team.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<StaffRepository>().deleteStaff(staff.id);
    await _loadStaff();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${staff.name} removed.')),
    );
  }

  Future<void> _resetDemoData() async {
    final bool confirmed = await ConfirmationDialog.show(
      context,
      title: 'Reset all data?',
      message: 'This will erase all projects, tasks, subtasks and staff, then restore the default admin account.',
      confirmLabel: 'Reset',
      isDestructive: true,
    );
    if (!confirmed) return;

    setState(() => _resetting = true);
    await HiveService.instance.resetDemoData();
    if (!mounted) return;
    setState(() => _resetting = false);
    await _loadStaff();
    
    // Log out if we reset data, since current user might no longer exist
    await _handleLogout();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = context.watch<ThemeCubit>().state;
    final Staff? currentUser = context.watch<CurrentUserCubit>().state;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isAdmin = currentUser?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          // ── Current user ──────────────────────────────────────────────────
          _SectionCard(
            title: 'Profile',
            trailing: FilledButton.tonalIcon(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Log Out'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (currentUser != null) ...[
                  Row(
                    children: <Widget>[
                      CircleAvatar(
                        backgroundColor: currentUser.isAdmin ? cs.primaryContainer : cs.secondaryContainer,
                        foregroundColor: currentUser.isAdmin ? cs.primary : cs.secondary,
                        child: Text(
                          currentUser.avatarInitials,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(currentUser.name, style: Theme.of(context).textTheme.titleMedium),
                            Text(currentUser.role.label, style: TextStyle(color: cs.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Staff management (Admin Only) ──────────────────────────────────────────────
          if (isAdmin) ...[
            _SectionCard(
              title: 'Staff Members',
              trailing: IconButton.filledTonal(
                icon: const Icon(Icons.person_add_rounded),
                onPressed: _addStaff,
                tooltip: 'Add staff member',
              ),
              child: _staffLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : _staff.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No staff members yet. Tap + to add one.',
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        )
                      : Column(
                          children: <Widget>[
                            for (final Staff s in _staff)
                              _StaffListTile(
                                staff: s,
                                onEdit: () => _editStaff(s),
                                onDelete: s.id == currentUser?.id ? null : () => _deleteStaff(s),
                              ),
                          ],
                        ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Appearance ────────────────────────────────────────────────────
          _SectionCard(
            title: 'Appearance',
            child: ThemeSelector(
              mode: themeMode,
              onChanged: (ThemeMode mode) =>
                  context.read<ThemeCubit>().changeTheme(mode),
            ),
          ),
          const SizedBox(height: 16),

          // ── About ─────────────────────────────────────────────────────────
          _SectionCard(
            title: 'About',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(AppConstants.appName,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(AppConstants.appTagline),
                const SizedBox(height: 8),
                Text(
                  'Version ${AppConstants.appVersion}',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          
          if (isAdmin) ...[
            const SizedBox(height: 16),
            // ── Reset data (Admin Only) ────────────────────────────────────────────────────
            _SectionCard(
              title: 'Data',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Erase all local data (projects, tasks, staff) and restore the default admin account.',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _resetting ? null : _resetDemoData,
                    icon: _resetting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.restart_alt),
                    label: const Text('Reset all data'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                          color:
                              Theme.of(context).colorScheme.error.withValues(alpha: 0.5)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Staff List Tile
// ─────────────────────────────────────────────────────────────────────────────

class _StaffListTile extends StatelessWidget {
  const _StaffListTile({
    required this.staff,
    required this.onEdit,
    this.onDelete,
  });

  final Staff staff;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: staff.isAdmin ? cs.primaryContainer : cs.secondaryContainer,
        foregroundColor: staff.isAdmin ? cs.primary : cs.secondary,
        child: Text(
          staff.avatarInitials,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      title: Text(staff.name,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        '${staff.email} · ${staff.role.label}',
        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
            tooltip: 'Edit',
          ),
          if (onDelete != null)
            IconButton(
              icon: Icon(Icons.delete_outline, size: 20,
                  color: cs.error),
              onPressed: onDelete,
              tooltip: 'Remove',
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section Card
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
