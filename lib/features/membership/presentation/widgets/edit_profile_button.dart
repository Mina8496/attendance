import 'package:attendance/core/l10n/app_text.dart';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../data/repositories/firestore_student_records_repository.dart';
import 'student_form_dialog.dart';

/// زرار "تعديل بياناتي": بيجيب بيانات المستخدم الحالي ويفتح نافذة التعديل.
class EditProfileButton extends StatelessWidget {
  const EditProfileButton({super.key, required this.uid});

  final String uid;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = await FirestoreStudentRecordsRepository().getUser(uid);
      if (!context.mounted) return;
      if (user == null) {
        messenger.showSnackBar(
          const SnackBar(content: AppText('Could not load your details.')),
        );
        return;
      }
      await showStudentFormDialog(context, editing: user);
    } catch (error, stackTrace) {
      developer.log('Load profile error', error: error, stackTrace: stackTrace);
      messenger.showSnackBar(
        const SnackBar(content: AppText('Could not load your details.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.manage_accounts),
      tooltip: AppText.translate(context, 'Edit my details'),
      onPressed: () => _open(context),
    );
  }
}
