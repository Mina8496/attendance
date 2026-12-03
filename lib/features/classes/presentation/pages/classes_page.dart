import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/user_role.dart';
import '../../data/datasources/classes_remote_data_source.dart';
import '../../data/repositories/classes_repository_impl.dart';
import '../../domain/entities/school_class.dart';
import '../cubit/classes_cubit.dart';
import '../cubit/classes_state.dart';
import 'class_details_page.dart';

class ClassesPage extends StatelessWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ClassesCubit(
        ClassesRepositoryImpl(FirestoreClassesRemoteDataSource()),
      ),
      child: const _ClassesView(),
    );
  }
}

class _ClassesView extends StatelessWidget {
  const _ClassesView();

  Future<void> _add(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddClassDialog(),
    );
    if (name != null && context.mounted) {
      context.read<ClassesCubit>().createClass(name);
    }
  }

  Future<void> _delete(BuildContext context, SchoolClass c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete class'),
        content: Text('Delete "${c.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<ClassesCubit>().deleteClass(c.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClassesCubit, ClassesState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Classes')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _add(context),
          tooltip: 'Add class',
          child: const Icon(Icons.add),
        ),
        body: BlocBuilder<ClassesCubit, ClassesState>(
          builder: (context, state) {
            switch (state.status) {
              case ClassesStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case ClassesStatus.failure:
                return const Center(child: Text('Could not load classes.'));
              case ClassesStatus.loaded:
                if (state.classes.isEmpty) {
                  return const Center(
                    child: Text('No classes yet. Tap + to add one.'),
                  );
                }
                return ListView.separated(
                  itemCount: state.classes.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = state.classes[index];
                    return ListTile(
                      title: Text(c.name),
                      subtitle: Text(
                        '${c.teacherIds.length} ${UserRole.teacher.label}'
                        ' • '
                        '${c.studentIds.length} ${UserRole.student.label}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete',
                        onPressed: () => _delete(context, c),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ClassDetailsPage(classId: c.id),
                        ),
                      ),
                    );
                  },
                );
            }
          },
        ),
      ),
    );
  }
}

class _AddClassDialog extends StatefulWidget {
  const _AddClassDialog();

  @override
  State<_AddClassDialog> createState() => _AddClassDialogState();
}

class _AddClassDialogState extends State<_AddClassDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New class'),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Class name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}