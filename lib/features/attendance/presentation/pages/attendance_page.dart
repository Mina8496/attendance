import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../classes/domain/entities/school_class.dart';
import '../../data/datasources/attendance_remote_data_source.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../../domain/entities/attendance_sheet.dart';
import '../../domain/entities/attendance_status.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({
    super.key,
    required this.schoolClass,
    required this.teacherId,
  });

  final SchoolClass schoolClass;
  final String teacherId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AttendanceCubit(
        schoolClass: schoolClass,
        teacherId: teacherId,
        repository: AttendanceRepositoryImpl(
          FirestoreAttendanceRemoteDataSource(),
        ),
      ),
      child: _AttendanceView(title: schoolClass.name),
    );
  }
}

Future<void> _pickDate(BuildContext context, DateTime current) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: current,
    firstDate: DateTime(2020),
    lastDate: DateTime.now(), // مفيش تسجيل لأيام جاية
  );
  if (picked != null && context.mounted) {
    context.read<AttendanceCubit>().changeDate(picked);
  }
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AttendanceCubit, AttendanceState>(
      listenWhen: (previous, current) =>
          (previous.errorMessage != current.errorMessage &&
              current.errorMessage != null) ||
          (previous.successMessage != current.successMessage &&
              current.successMessage != null),
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: AppText(state.errorMessage ?? state.successMessage!),
            ),
          );
      },
      child: BlocBuilder<AttendanceCubit, AttendanceState>(
        builder: (context, state) {
          final canSave =
              state.loadStatus == AttendanceLoadStatus.ready &&
              state.students.isNotEmpty;
          return Scaffold(
            appBar: AppBar(title: AppText(title)),
            body: _body(context, state),
            bottomNavigationBar: canSave
                ? SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton(
                        onPressed: state.isSaving
                            ? null
                            : context.read<AttendanceCubit>().save,
                        child: state.isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const AppText('Save'),
                      ),
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, AttendanceState state) {
    final cubit = context.read<AttendanceCubit>();

    switch (state.loadStatus) {
      case AttendanceLoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case AttendanceLoadStatus.failure:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppText('Could not load attendance.'),
              TextButton(onPressed: cubit.retry, child: const AppText('Retry')),
            ],
          ),
        );
      case AttendanceLoadStatus.ready:
        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.event),
              title: AppText(dateKey(state.date)),
              subtitle: state.alreadyRecorded
                  ? const AppText('Already recorded. Saving will update it.')
                  : null,
              trailing: TextButton(
                onPressed: () => _pickDate(context, state.date),
                child: const AppText('Change'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      Localizations.localeOf(context).languageCode == 'ar'
                          ? 'تم تسجيل ${state.marks.length} من ${state.students.length}'
                          : 'Marked ${state.marks.length} of ${state.students.length}',
                    ),
                  ),
                  TextButton(
                    onPressed: state.students.isEmpty
                        ? null
                        : () => cubit.markAll(AttendanceStatus.present),
                    child: const AppText('All present'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: state.students.isEmpty
                  ? Center(
                      child: AppText(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'لا يوجد مخدومون في هذا الفصل حتى الآن.'
                            : 'No students in this class yet.',
                      ),
                    )
                  : ListView.separated(
                      itemCount: state.students.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final student = state.students[index];
                        final mark = state.marks[student.uid];
                        return ListTile(
                          title: AppText(
                            student.displayName ?? student.email ?? 'No name',
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SegmentedButton<AttendanceStatus>(
                              emptySelectionAllowed: true,
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: [
                                for (final s in AttendanceStatus.values)
                                  ButtonSegment(
                                    value: s,
                                    label: AppText(s.label),
                                  ),
                              ],
                              selected: mark == null ? {} : {mark},
                              onSelectionChanged: (selection) {
                                if (selection.isNotEmpty) {
                                  cubit.mark(student.uid, selection.first);
                                }
                              },
                            ),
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
