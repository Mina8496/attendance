import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_membership_repository.dart';
import '../../domain/entities/join_request.dart';
import '../cubit/join_requests_cubit.dart';
import '../cubit/join_requests_state.dart';
import '../cubit/load_status.dart';

/// الخادم أو المدير يراجع طلبات الانضمام للفصل.
/// canAssignTeacher (للمدير بس): يظهر زرار "Approve as teacher".
class JoinRequestsPage extends StatelessWidget {
  const JoinRequestsPage({
    super.key,
    required this.classId,
    required this.className,
    this.canAssignTeacher = false,
  });

  final String classId;
  final String className;
  final bool canAssignTeacher;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => JoinRequestsCubit(
        classId: classId,
        repository: FirestoreMembershipRepository(),
      ),
      child: _View(className: className, canAssignTeacher: canAssignTeacher),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.className, required this.canAssignTeacher});

  final String className;
  final bool canAssignTeacher;

  Future<void> _approveAsTeacher(
    BuildContext context,
    JoinRequestsCubit cubit,
    JoinRequest request,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Make teacher?'),
        content: Text(
          '${request.studentName} will become a teacher of ${request.className}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Make teacher'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.approveAsTeacher(request);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<JoinRequestsCubit, JoinRequestsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Requests: $className')),
        body: BlocBuilder<JoinRequestsCubit, JoinRequestsState>(
          builder: (context, state) {
            switch (state.loadStatus) {
              case LoadStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case LoadStatus.failure:
                return const Center(child: Text('Could not load requests.'));
              case LoadStatus.ready:
                if (state.requests.isEmpty) {
                  return const Center(child: Text('No pending requests.'));
                }
                final cubit = context.read<JoinRequestsCubit>();
                return ListView.separated(
                  itemCount: state.requests.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final request = state.requests[index];
                    return ListTile(
                      title: Text(request.studentName),
                      subtitle: Text(request.studentPhone ?? 'No phone'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            tooltip: canAssignTeacher
                                ? 'Approve as student'
                                : 'Approve',
                            onPressed: () => cubit.approve(request),
                          ),
                          if (canAssignTeacher)
                            IconButton(
                              icon: const Icon(Icons.school),
                              tooltip: 'Approve as teacher',
                              onPressed: () =>
                                  _approveAsTeacher(context, cubit, request),
                            ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            tooltip: 'Reject',
                            onPressed: () => cubit.reject(request),
                          ),
                        ],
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