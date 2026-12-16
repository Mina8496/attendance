import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../data/repositories/firestore_student_records_repository.dart';
import '../cubit/student_form_cubit.dart';
import '../cubit/student_form_state.dart';

/// نافذة إضافة مخدوم من غير حساب (أو تعديله لو editing موجود).
Future<void> showStudentFormDialog(
  BuildContext context, {
  String? classId,
  AppUser? editing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => StudentFormCubit(
        repository: FirestoreStudentRecordsRepository(),
        classId: classId,
        editing: editing,
      ),
      child: _StudentFormDialog(editing: editing),
    ),
  );
}

class _StudentFormDialog extends StatefulWidget {
  const _StudentFormDialog({this.editing});

  final AppUser? editing;

  @override
  State<_StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends State<_StudentFormDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.editing?.displayName ?? '',
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.editing?.phone ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StudentFormCubit, StudentFormState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == StudentFormStatus.saved,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) {
        final saving = state.status == StudentFormStatus.saving;
        return AlertDialog(
          title: AppText(
                        widget.editing == null ? 'Add student' : 'Edit details',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(label: AppText('Name')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phone,
                enabled: !saving,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  label: AppText('Phone (optional)'),
                ),
              ),
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AppText(
                    state.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(context).pop(),
              child: const AppText('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () => context.read<StudentFormCubit>().submit(
                      name: _name.text,
                      phone: _phone.text,
                    ),
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const AppText('Save'),
            ),
          ],
        );
      },
    );
  }
}
