import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_membership_repository.dart';
import '../cubit/join_requests_cubit.dart';
import '../cubit/join_requests_state.dart';
import '../cubit/load_status.dart';

/// الخادم أو المدير يراجع طلبات انضمام المخدومين للفصل
class JoinRequestsPage extends StatelessWidget {
  const JoinRequestsPage({
    super.key,
    required this.classId,
    required this.className,
  });

  final String classId;
  final String className;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => JoinRequestsCubit(
        classId: classId,
        repository: FirestoreMembershipRepository(),
      ),
      child: _View(className: className),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.className});

  final String className;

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
                            tooltip: 'Approve',
                            onPressed: () => cubit.approve(request),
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