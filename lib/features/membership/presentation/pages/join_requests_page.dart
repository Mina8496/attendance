import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:attendance/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_membership_repository.dart';
import '../../domain/entities/join_request.dart';
import '../cubit/join_requests_cubit.dart';
import '../cubit/join_requests_state.dart';
import '../cubit/load_status.dart';

/// الخادم أو المدير يراجع طلبات الانضمام للفصل.
/// canAssignTeacher (للمدير بس): يظهر زرار "Make teacher".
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
        title: const AppText('Make teacher?'),
        content: AppText(
          '${request.studentName} will become a teacher of ${request.className}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const AppText('Make teacher'),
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
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: AppText('Join requests: $className')),
        body: BlocBuilder<JoinRequestsCubit, JoinRequestsState>(
          builder: (context, state) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(
              key: ValueKey(state.loadStatus),
              child: _content(context, state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, JoinRequestsState state) {
    switch (state.loadStatus) {
      case LoadStatus.loading:
        return const LoadingView();
      case LoadStatus.failure:
        return const ErrorView(message: 'Could not load requests.');
      case LoadStatus.ready:
        if (state.requests.isEmpty) {
          return const EmptyView(
            icon: Icons.how_to_reg,
            title: 'No pending requests',
            message: 'New join requests for this class will appear here.',
          );
        }
        final cubit = context.read<JoinRequestsCubit>();
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          itemCount: state.requests.length,
          itemBuilder: (context, index) {
            final request = state.requests[index];
            return AnimatedAppear(
              index: index,
              child: _RequestCard(
                request: request,
                canAssignTeacher: canAssignTeacher,
                onApprove: () => cubit.approve(request),
                onMakeTeacher: () => _approveAsTeacher(context, cubit, request),
                onReject: () => cubit.reject(request),
              ),
            );
          },
        );
    }
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.canAssignTeacher,
    required this.onApprove,
    required this.onMakeTeacher,
    required this.onReject,
  });

  final JoinRequest request;
  final bool canAssignTeacher;
  final VoidCallback onApprove;
  final VoidCallback onMakeTeacher;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(name: request.studentName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(request.studentName, style: text.titleMedium),
                      AppText(
                        request.studentPhone ?? 'No phone',
                        style: text.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check),
                  label: AppText(
                    canAssignTeacher ? 'Approve as student' : 'Approve',
                  ),
                ),
                if (canAssignTeacher)
                  FilledButton.tonalIcon(
                    onPressed: onMakeTeacher,
                    icon: const Icon(Icons.school),
                    label: const AppText('Make teacher'),
                  ),
                TextButton.icon(
                  onPressed: onReject,
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  icon: const Icon(Icons.close),
                  label: const AppText('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}