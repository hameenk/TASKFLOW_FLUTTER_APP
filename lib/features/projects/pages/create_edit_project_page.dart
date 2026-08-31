import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/common_widgets.dart';
import '../../../domain/entities/project.dart';
import '../bloc/project_bloc.dart';

const Uuid _uuid = Uuid();

class CreateEditProjectPage extends StatefulWidget {
  const CreateEditProjectPage({super.key, this.existingProject});

  final Project? existingProject;

  bool get isEditing => existingProject != null;

  @override
  State<CreateEditProjectPage> createState() => _CreateEditProjectPageState();
}

class _CreateEditProjectPageState extends State<CreateEditProjectPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.existingProject?.name ?? '');
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.existingProject?.description ?? '');

  bool _dirty = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_markDirty);
    _descriptionController.addListener(_markDirty);
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    return ConfirmationDialog.show(
      context,
      title: 'Discard changes?',
      message: 'You have unsaved changes that will be lost.',
      confirmLabel: 'Discard',
      isDestructive: true,
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    final Project project = widget.isEditing
        ? widget.existingProject!.copyWith(
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
          )
        : Project(
            id: _uuid.v4(),
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            createdAt: DateTime.now(),
          );

    if (widget.isEditing) {
      context.read<ProjectBloc>().add(ProjectUpdated(project));
    } else {
      context.read<ProjectBloc>().add(ProjectCreated(project));
    }

    if (!mounted) return;
    _dirty = false;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (bool didPop, _) async {
        if (didPop) return;
        final bool shouldPop = await _confirmDiscard();
        if (shouldPop && mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.isEditing ? 'Edit Project' : 'New Project')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              AppTextField(
                label: 'Project name',
                controller: _nameController,
                hint: 'e.g. Mobile App Revamp',
                validator: (String? value) =>
                    (value == null || value.trim().isEmpty) ? 'Project name is required' : null,
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'Description',
                controller: _descriptionController,
                hint: 'What is this project about?',
                maxLines: 4,
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                label: widget.isEditing ? 'Save changes' : 'Create project',
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
