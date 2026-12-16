import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';

/// رسالة تأكيد قبل شيل عضو من الفصل (عشان ما يتشالش بالغلط).
Future<bool> confirmRemoveFromClass(
  BuildContext context, {
  required String name,
  required bool hasAccount,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const AppText('Remove from class?'),
      content: AppText(
        hasAccount
            ? '$name will be removed from this class.'
            : '$name will be removed from this class. '
                  'This student has no account, so only the admin can add them back.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const AppText('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const AppText('Remove'),
        ),
      ],
    ),
  );
  return ok ?? false;
}