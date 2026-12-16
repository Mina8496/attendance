import 'package:attendance/core/l10n/app_text.dart';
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
      title: AppText(
        'Link ${record.displayName ?? AppText.translate(dialogContext, 'student')}',
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 320,
        child: sorted.isEmpty
            ? const Center(
                child: AppText(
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
                    title: AppText(account.displayName ?? 'No name'),
                    subtitle: AppText(account.contact),
                    trailing: samePhone(account)
                        ? const Chip(label: AppText('Same phone'))
                        : null,
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: itemContext,
                        builder: (confirmContext) => AlertDialog(
                          title: const AppText('Send link request?'),
                          content: AppText(
                            'The admin will merge "${record.displayName ?? AppText.translate(confirmContext, 'this student')}" '
                            'into "${account.displayName ?? account.email ?? AppText.translate(confirmContext, 'this account')}". '
                            'Attendance history moves to the account.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(false),
                              child: const AppText('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(true),
                              child: const AppText('Send'),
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
          child: const AppText('Close'),
        ),
      ],
    ),
  );
}
