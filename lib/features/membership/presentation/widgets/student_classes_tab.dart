import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../classes/domain/entities/school_class.dart';
import '../cubit/load_status.dart';
import '../cubit/student_classes_cubit.dart';
import '../cubit/student_classes_state.dart';

/// قايمة الفصول: المخدوم يشوفها ويطلب الانضمام.
/// Pending accounts can choose one class and cannot cancel their request.
class StudentClassesTab extends StatelessWidget {
  const StudentClassesTab({super.key, this.isPending = false});

  final bool isPending;

  String _t(BuildContext context, String ar, String en) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  Future<void> _confirmAndRequest(
    BuildContext context,
    StudentClassesCubit cubit,
    SchoolClass schoolClass,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: AppText(_t(dialogContext, 'تأكيد اختيار الفصل', 'Confirm class selection')),
        content: AppText(
          Localizations.localeOf(dialogContext).languageCode == 'ar'
              ? 'هتختار فصل "${schoolClass.name}". مش هتقدر تغيّره وإنت مستني الموافقة. متأكد؟'
              : 'You will choose "${schoolClass.name}". You cannot change it while approval is pending. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: AppText(_t(dialogContext, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: AppText(_t(dialogContext, 'تأكيد', 'Confirm')),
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
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: BlocBuilder<StudentClassesCubit, StudentClassesState>(
        builder: (context, state) {
          switch (state.loadStatus) {
            case LoadStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case LoadStatus.failure:
              return Center(
                child: AppText(_t(context, 'مقدرناش نحمّل الفصول.', 'Could not load classes.')),
              );
            case LoadStatus.ready:
              if (state.items.isEmpty) {
                return Center(
                  child: AppText(_t(context, 'مفيش فصول لسه.', 'No classes yet.')),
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
                        title: AppText(c.name),
                        trailing: Chip(label: AppText(_t(context, 'منضم', 'Joined'))),
                      );
                    case ClassMembership.requested:
                      return ListTile(
                        title: AppText(c.name),
                        subtitle: AppText(
                          _t(context, 'في انتظار الموافقة', 'Waiting for approval'),
                        ),
                        trailing: isPending
                            ? null
                            : TextButton(
                                onPressed: () => cubit.cancelRequest(c.id),
                                child: AppText(_t(context, 'إلغاء', 'Cancel')),
                              ),
                      );
                    case ClassMembership.none:
                      return ListTile(
                        title: AppText(c.name),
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
                          child: AppText(_t(context, 'اختيار', 'Request to join')),
                        ),
                      );
                  }
                },
              );
              if (!isPending) return list;
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: AppText(
                      _t(
                        context,
                        'اختار فصلك (فصل واحد بس). مش هتقدر تغيّره وإنت مستني الموافقة.',
                        'Choose your class (one class only). You cannot change it while approval is pending.',
                      ),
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
    return content;
  }
}
