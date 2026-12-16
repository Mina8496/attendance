import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../data/repositories/firestore_student_records_repository.dart';
import '../cubit/link_student_cubit.dart';
import '../cubit/link_student_state.dart';
import '../cubit/load_status.dart';

/// المدير يربط مخدوم من غير حساب بحساب حقيقي.
Future<void> showLinkStudentDialog(BuildContext context, AppUser record) async {
  final messenger = ScaffoldMessenger.of(context);
  final linked = await showDialog<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => LinkStudentCubit(
        repository: FirestoreStudentRecordsRepository(),
        record: record,
      ),
      child: _LinkStudentDialog(record: record),
    ),
  );
  if (linked == true) {
    messenger.showSnackBar(
      const SnackBar(content: AppText('Student linked to the account.')),
    );
  }
}

class _LinkStudentDialog extends StatelessWidget {
  const _LinkStudentDialog({required this.record});

  final AppUser record;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LinkStudentCubit, LinkStudentState>(
      listenWhen: (previous, current) => !previous.linked && current.linked,
      listener: (context, state) => Navigator.of(context).pop(true),
      builder: (context, state) {
        return AlertDialog(
          title: AppText(
            'Link ${record.displayName ?? AppText.translate(context, 'student')}',
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 380,
            child: _content(context, state),
          ),
          actions: [
            TextButton(
              onPressed: state.linking
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: const AppText('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Widget _content(BuildContext context, LinkStudentState state) {
    if (state.linking) {
      return const Center(child: CircularProgressIndicator());
    }
    switch (state.loadStatus) {
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.failure:
        return const Center(child: AppText('Could not load accounts.'));
      case LoadStatus.ready:
        final visible = state.visibleCandidates;
        return Column(
          children: [
            TextField(
              onChanged: context.read<LinkStudentCubit>().setQuery,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: AppText.translate(context, 'Search accounts'),
              ),
            ),
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AppText(
                  state.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(child: AppText('No accounts found.'))
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final account = visible[index];
                        final phone = record.phone;
                        final samePhone =
                            phone != null &&
                            phone.isNotEmpty &&
                            account.phone == phone;
                        return ListTile(
                          title: AppText(account.displayName ?? 'No name'),
                          subtitle: AppText(account.contact),
                          trailing: samePhone
                              ? const Chip(label: AppText('Same phone'))
                              : null,
                          onTap: () => _confirmAndLink(context, account),
                        );
                      },
                    ),
            ),
          ],
        );
    }
  }

  Future<void> _confirmAndLink(BuildContext context, AppUser account) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText('Link account?'),
        content: AppText(
          '${record.displayName ?? AppText.translate(dialogContext, 'This student')} will be merged into '
          '${account.displayName ?? account.email ?? AppText.translate(dialogContext, 'this account')}. '
          'Classes and attendance history move to the account. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const AppText('Link'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<LinkStudentCubit>().link(account);
    }
  }
}
