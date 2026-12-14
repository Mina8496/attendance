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
      title: const Text('Remove from class?'),
      content: Text(
        hasAccount
            ? '$name will be removed from this class.'
            : '$name will be removed from this class. '
                  'This student has no account, so only the admin can add them back.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  return ok ?? false;
}