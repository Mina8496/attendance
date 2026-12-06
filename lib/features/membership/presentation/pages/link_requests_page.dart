import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_student_records_repository.dart';
import '../../domain/entities/link_request.dart';
import '../cubit/link_requests_cubit.dart';
import '../cubit/link_requests_state.dart';
import '../cubit/load_status.dart';

/// المدير يراجع طلبات الربط في الفصل: موافقة (دمج) أو رفض.
class LinkRequestsPage extends StatelessWidget {
  const LinkRequestsPage({
    super.key,
    required this.classId,
    required this.className,
  });

  final String classId;
  final String className;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LinkRequestsCubit(
        classId: classId,
        repository: FirestoreStudentRecordsRepository(),
      ),
      child: _View(className: className),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.className});

  final String className;

  Future<void> _confirmApprove(
    BuildContext context,
    LinkRequestsCubit cubit,
    LinkRequest request,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Link account?'),
        content: Text(
          '"${request.recordName}" will be merged into "${request.accountName}". '
          'Classes and attendance history move to the account. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Link'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.approve(request);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LinkRequestsCubit, LinkRequestsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Link requests: $className')),
        body: BlocBuilder<LinkRequestsCubit, LinkRequestsState>(
          builder: (context, state) {
            switch (state.loadStatus) {
              case LoadStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case LoadStatus.failure:
                return const Center(
                  child: Text('Could not load link requests.'),
                );
              case LoadStatus.ready:
                if (state.requests.isEmpty) {
                  return const Center(child: Text('No link requests.'));
                }
                final cubit = context.read<LinkRequestsCubit>();
                return Column(
                  children: [
                    if (state.busy) const LinearProgressIndicator(),
                    Expanded(
                      child: ListView.separated(
                        itemCount: state.requests.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final request = state.requests[index];
                          return ListTile(
                            title: Text(
                              '${request.recordName} → ${request.accountName}',
                            ),
                            subtitle: const Text(
                              'Merge the student without an account into this account',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.check,
                                    color: Colors.green,
                                  ),
                                  tooltip: 'Approve',
                                  onPressed: state.busy
                                      ? null
                                      : () => _confirmApprove(
                                          context,
                                          cubit,
                                          request,
                                        ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Reject',
                                  onPressed: state.busy
                                      ? null
                                      : () => cubit.reject(request),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
            }
          },
        ),
      ),
    );
  }
}