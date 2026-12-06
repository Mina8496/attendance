import 'package:flutter/material.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../cubit/link_requests_cubit.dart';

/// الخادم يختار الحساب (من أعضاء فصله) عشان يطلب ربط السجل [record] بيه.
Future<void> showRequestLinkDialog(
  BuildContext context, {
  required LinkRequestsCubit cubit,
  required AppUser record,
  required List<AppUser> candidates,
}) {
  final phone = record.phone;
  bool samePhone(AppUser a) =>
      phone != null && phone.isNotEmpty && a.phone == phone;

  // اللي بنفس التليفون فوق، وبعدين بالاسم
  final sorted = [...candidates]
    ..sort((a, b) {
      final byPhone = (samePhone(b) ? 1 : 0) - (samePhone(a) ? 1 : 0);
      if (byPhone != 0) return byPhone;
      return (a.displayName ?? '').toLowerCase().compareTo(
        (b.displayName ?? '').toLowerCase(),
      );
    });

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Link ${record.displayName ?? 'student'}'),
      content: SizedBox(
        width: double.maxFinite,
        height: 320,
        child: sorted.isEmpty
            ? const Center(
                child: Text(
                  'No student with an account in this class yet. '
                  'Approve their join request first.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.builder(
                itemCount: sorted.length,
                itemBuilder: (itemContext, index) {
                  final account = sorted[index];
                  return ListTile(
                    title: Text(account.displayName ?? 'No name'),
                    subtitle: Text(account.contact),
                    trailing: samePhone(account)
                        ? const Chip(label: Text('Same phone'))
                        : null,
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: itemContext,
                        builder: (confirmContext) => AlertDialog(
                          title: const Text('Send link request?'),
                          content: Text(
                            'The admin will merge "${record.displayName ?? 'this student'}" '
                            'into "${account.displayName ?? account.email ?? 'this account'}". '
                            'Attendance history moves to the account.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(true),
                              child: const Text('Send'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && itemContext.mounted) {
                        cubit.requestLink(record: record, account: account);
                        Navigator.of(itemContext).pop();
                      }
                    },
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}