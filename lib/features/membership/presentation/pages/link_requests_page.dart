import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:attendance/core/widgets/user_avatar.dart';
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
        title: const AppText('Link account?'),
        content: AppText(
          '"${request.recordName}" will be merged into "${request.accountName}". '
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
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: AppText('Link requests: $className')),
        body: BlocBuilder<LinkRequestsCubit, LinkRequestsState>(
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

  Widget _content(BuildContext context, LinkRequestsState state) {
    switch (state.loadStatus) {
      case LoadStatus.loading:
        return const LoadingView();
      case LoadStatus.failure:
        return const ErrorView(message: 'Could not load link requests.');
      case LoadStatus.ready:
        if (state.requests.isEmpty) {
          return const EmptyView(
            icon: Icons.link,
            title: 'No link requests',
            message:
                'When a teacher asks to link a student to an account, it will appear here.',
          );
        }
        final cubit = context.read<LinkRequestsCubit>();
        return Column(
          children: [
            if (state.busy) const LinearProgressIndicator(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                itemCount: state.requests.length,
                itemBuilder: (context, index) {
                  final request = state.requests[index];
                  return AnimatedAppear(
                    index: index,
                    child: _LinkCard(
                      request: request,
                      busy: state.busy,
                      onApprove: () => _confirmApprove(context, cubit, request),
                      onReject: () => cubit.reject(request),
                    ),
                  );
                },
              ),
            ),
          ],
        );
    }
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.request,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final LinkRequest request;
  final bool busy;
  final VoidCallback onApprove;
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
                Expanded(
                  child: _Person(
                    name: request.recordName,
                    caption: 'Without account',
                  ),
                ),
                Icon(Icons.arrow_forward, color: scheme.primary),
                Expanded(
                  child: _Person(name: request.accountName, caption: 'Account'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppText(
              'Approving merges the classes and attendance history into the account.',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: busy ? null : onApprove,
                  icon: const Icon(Icons.merge_type),
                  label: const AppText('Approve (merge)'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onReject,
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

class _Person extends StatelessWidget {
  const _Person({required this.name, required this.caption});

  final String name;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        UserAvatar(name: name),
        const SizedBox(height: 6),
        AppText(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        AppText(
          caption,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
