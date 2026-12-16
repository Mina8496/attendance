import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/user_role.dart';
import '../../domain/entities/school_class.dart';
import '../cubit/classes_cubit.dart';
import '../cubit/classes_state.dart';
import 'class_details_page.dart';

/// بيفتح نافذة اسم الفصل الجديد ويضيفه.
/// لازم الـ context يكون تحت ClassesCubit (الشاشة الرئيسية للمدير بتوفره).
Future<void> showAddClassDialog(BuildContext context) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) =>
        const _ClassNameDialog(title: 'New class', confirmLabel: 'Add'),
  );
  if (name != null && context.mounted) {
    context.read<ClassesCubit>().createClass(name);
  }
}

/// بيفتح نافذة تعديل اسم الفصل (الاسم القديم مكتوب جواها)
Future<void> showRenameClassDialog(
  BuildContext context,
  SchoolClass schoolClass,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _ClassNameDialog(
      title: 'Rename class',
      confirmLabel: 'Save',
      initialName: schoolClass.name,
    ),
  );
  if (name != null && context.mounted) {
    context.read<ClassesCubit>().renameClass(schoolClass.id, name);
  }
}

/// تاب الفصول عند المدير (من غير Scaffold، لإنه جوه الشريط السفلي)
class ClassesTab extends StatelessWidget {
  const ClassesTab({super.key});

  Future<void> _delete(BuildContext context, SchoolClass c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText('Delete class'),
        content: AppText(
          'Delete "${c.name}"? Its members are not deleted, '
          'but the class itself cannot be restored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const AppText('Delete'),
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
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: BlocBuilder<ClassesCubit, ClassesState>(
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(state.status),
            child: _content(context, state),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ClassesState state) {
    switch (state.status) {
      case ClassesStatus.loading:
        return const LoadingView();
      case ClassesStatus.failure:
        return const ErrorView(message: 'Could not load classes.');
      case ClassesStatus.loaded:
        if (state.classes.isEmpty) {
          return const EmptyView(
            icon: Icons.class_outlined,
            title: 'No classes yet',
            message: 'Tap "Add class" to create the first one.',
          );
        }
        return ListView.builder(
          // مسافة تحت عشان زرار Add class ما يغطيش آخر فصل
          padding: const EdgeInsets.only(top: 8, bottom: 96),
          itemCount: state.classes.length,
          itemBuilder: (context, index) {
            final c = state.classes[index];
            return AnimatedAppear(
              index: index,
              child: _ClassCard(
                schoolClass: c,
                onOpen: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ClassDetailsPage(classId: c.id),
                  ),
                ),
                onRename: () => showRenameClassDialog(context, c),
                onDelete: () => _delete(context, c),
              ),
            );
          },
        );
    }
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.schoolClass,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  final SchoolClass schoolClass;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          child: const Icon(Icons.class_),
        ),
        title: AppText(
          schoolClass.name,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _CountPill(
                icon: Icons.school_outlined,
                text:
                    '${schoolClass.teacherIds.length} ${UserRole.teacher.label}',
              ),
              _CountPill(
                icon: Icons.groups_outlined,
                text:
                    '${schoolClass.studentIds.length} ${UserRole.student.label}',
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: AppText.translate(context, 'Rename class'),
              onPressed: onRename,
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: scheme.error),
              tooltip: AppText.translate(context, 'Delete class'),
              onPressed: onDelete,
            ),
          ],
        ),
        onTap: onOpen,
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        AppText(text, style: TextStyle(color: color)),
      ],
    );
  }
}


class _ClassNameDialog extends StatefulWidget {
  const _ClassNameDialog({
    required this.title,
    required this.confirmLabel,
    this.initialName = '',
  });

  final String title;
  final String confirmLabel;
  final String initialName;

  @override
  State<_ClassNameDialog> createState() => _ClassNameDialogState();
}

class _ClassNameDialogState extends State<_ClassNameDialog> {
  late final _name = TextEditingController(text: widget.initialName);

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
      title: AppText(widget.title),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(label: AppText('Class name')),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const AppText('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: AppText(widget.confirmLabel)),
      ],
    );
  }
}
