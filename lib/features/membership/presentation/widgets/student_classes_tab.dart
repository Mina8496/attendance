import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/load_status.dart';
import '../cubit/student_classes_cubit.dart';
import '../cubit/student_classes_state.dart';

/// قايمة الفصول: المخدوم يشوفها ويطلب الانضمام.
/// isPending = الحساب لسه مستني القبول: من غير إلغاء وبحد أقصى للطلبات.
class StudentClassesTab extends StatelessWidget {
  const StudentClassesTab({super.key, this.isPending = false});

  final bool isPending;

  @override
  Widget build(BuildContext context) {
    return BlocListener<StudentClassesCubit, StudentClassesState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: BlocBuilder<StudentClassesCubit, StudentClassesState>(
        builder: (context, state) {
          switch (state.loadStatus) {
            case LoadStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case LoadStatus.failure:
              return const Center(child: Text('Could not load classes.'));
            case LoadStatus.ready:
              if (state.items.isEmpty) {
                return const Center(child: Text('No classes yet.'));
              }
              final cubit = context.read<StudentClassesCubit>();
              final limitReached =
                  isPending && state.requestedCount >= kMaxPendingRequests;
              final list = ListView.separated(
                itemCount: state.items.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  final c = item.schoolClass;
                  switch (item.membership) {
                    case ClassMembership.member:
                      return ListTile(
                        title: Text(c.name),
                        trailing: const Chip(label: Text('Joined')),
                      );
                    case ClassMembership.requested:
                      return ListTile(
                        title: Text(c.name),
                        subtitle: const Text('Waiting for approval'),
                        trailing: isPending
                            ? null
                            : TextButton(
                                onPressed: () => cubit.cancelRequest(c.id),
                                child: const Text('Cancel'),
                              ),
                      );
                    case ClassMembership.none:
                      return ListTile(
                        title: Text(c.name),
                        trailing: FilledButton.tonal(
                          onPressed: limitReached
                              ? null
                              : () => cubit.requestToJoin(c),
                          child: const Text('Request to join'),
                        ),
                      );
                  }
                },
              );
              if (!isPending) return list;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Text(
                      'Choose your class (up to $kMaxPendingRequests). '
                      'You cannot cancel while waiting.',
                    ),
                  ),
                  Expanded(child: list),
                ],
              );
          }
        },
      ),
    );
  }
}