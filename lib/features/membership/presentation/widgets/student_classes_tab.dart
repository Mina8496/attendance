import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../classes/domain/entities/school_class.dart';
import '../cubit/load_status.dart';
import '../cubit/student_classes_cubit.dart';
import '../cubit/student_classes_state.dart';

/// قايمة الفصول: المخدوم يشوفها ويطلب الانضمام.
/// isPending = الحساب لسه مستني القبول: عربي، فصل واحد بس، ومن غير إلغاء.
class StudentClassesTab extends StatelessWidget {
  const StudentClassesTab({super.key, this.isPending = false});

  final bool isPending;

  /// الشاشة عربي للحساب الجديد، وإنجليزي لباقي المخدومين
  String _t(String ar, String en) => isPending ? ar : en;

  Future<void> _confirmAndRequest(
    BuildContext context,
    StudentClassesCubit cubit,
    SchoolClass schoolClass,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد اختيار الفصل'),
        content: Text(
          'هتختار فصل "${schoolClass.name}". '
          'مش هتقدر تغيّره وإنت مستني الموافقة. متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.requestToJoin(schoolClass);
  }

  @override
  Widget build(BuildContext context) {
    final content = BlocListener<StudentClassesCubit, StudentClassesState>(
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
              return Center(
                child: Text(_t('مقدرناش نحمّل الفصول.', 'Could not load classes.')),
              );
            case LoadStatus.ready:
              if (state.items.isEmpty) {
                return Center(
                  child: Text(_t('مفيش فصول لسه.', 'No classes yet.')),
                );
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
                        trailing: Chip(label: Text(_t('منضم', 'Joined'))),
                      );
                    case ClassMembership.requested:
                      return ListTile(
                        title: Text(c.name),
                        subtitle: Text(
                          _t('في انتظار الموافقة', 'Waiting for approval'),
                        ),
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
                              : () {
                                  if (isPending) {
                                    _confirmAndRequest(context, cubit, c);
                                  } else {
                                    cubit.requestToJoin(c);
                                  }
                                },
                          child: Text(_t('اختيار', 'Request to join')),
                        ),
                      );
                  }
                },
              );
              if (!isPending) return list;
              return Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Text(
                      'اختار فصلك (فصل واحد بس). '
                      'مش هتقدر تغيّره وإنت مستني الموافقة.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(child: list),
                ],
              );
          }
        },
      ),
    );

    // الحساب الجديد: الشاشة من اليمين لليسار
    return isPending
        ? Directionality(textDirection: TextDirection.rtl, child: content)
        : content;
  }
}