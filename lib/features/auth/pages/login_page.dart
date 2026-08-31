import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/repositories/staff_repository.dart';
import '../../settings/cubit/current_user_cubit.dart';

import '../bloc/login_bloc.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LoginBloc>(
      create: (BuildContext context) =>
          LoginBloc(context.read<StaffRepository>())
            ..add(const LoginStaffRequested()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatelessWidget {
  const _LoginView();

  Future<void> _handleStaffSelected(BuildContext context, Staff staff) async {
    if (staff.isAdmin) {
      final bool? success = await showDialog<bool>(
        context: context,
        builder: (_) => const _PasswordDialog(),
      );
      if (success != true) return; // Cancelled or failed
    }

    if (!context.mounted) return;
    await context.read<CurrentUserCubit>().selectUser(staff);
    if (!context.mounted) return;
    context.go('/projects');
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/taskflow_logo.png',
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      semanticLabel: '${AppConstants.appName} logo',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Welcome to ${AppConstants.appName}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Select your profile to continue.',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 32),
                BlocBuilder<LoginBloc, LoginState>(
                  builder: (BuildContext context, LoginState state) {
                    if (state.status == LoginStatus.initial ||
                        state.status == LoginStatus.loading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state.status == LoginStatus.failure) {
                      return Text(
                        'Failed to load staff list.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.error),
                      );
                    } else if (state.staffList.isEmpty) {
                      return Text(
                        'No staff found. Please reset demo data or reinstall.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.error),
                      );
                    } else {
                      return Card(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: state.staffList.length,
                          separatorBuilder: (BuildContext context, int index) =>
                              const Divider(height: 1),
                          itemBuilder: (BuildContext context, int index) {
                            final Staff staff = state.staffList[index];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: staff.isAdmin
                                    ? cs.primaryContainer
                                    : cs.secondaryContainer,
                                foregroundColor: staff.isAdmin
                                    ? cs.primary
                                    : cs.secondary,
                                child: Text(
                                  staff.avatarInitials,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              title: Text(
                                staff.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(staff.role.label),
                              trailing: staff.isAdmin
                                  ? const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 20,
                                    )
                                  : const Icon(Icons.chevron_right_rounded),
                              onTap: () => _handleStaffSelected(context, staff),
                            );
                          },
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;
  bool _error = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text == '1234') {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = true);
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Admin Password'),
      content: TextField(
        controller: _controller,
        obscureText: _obscure,
        keyboardType: TextInputType.visiblePassword,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Password',
          errorText: _error ? 'Incorrect password.' : null,
          suffixIcon: IconButton(
            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        onChanged: (_) {
          if (_error) setState(() => _error = false);
        },
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Unlock')),
      ],
    );
  }
}
