import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/features/membership/presentation/widgets/edit_profile_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../attendance/presentation/widgets/attendance_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../membership/data/repositories/firestore_membership_repository.dart';
import '../../../membership/presentation/cubit/student_classes_cubit.dart';
import '../../../membership/presentation/widgets/student_classes_tab.dart';
import '../../data/datasources/student_attendance_remote_data_source.dart';
import '../../data/repositories/student_attendance_repository_impl.dart';
import '../cubit/student_attendance_cubit.dart';
import '../cubit/student_attendance_state.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key, required this.student});

  final AppUser student;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => StudentAttendanceCubit(
            studentId: student.uid,
            repository: StudentAttendanceRepositoryImpl(
              FirestoreStudentAttendanceRemoteDataSource(),
            ),
          ),
        ),
        BlocProvider(
          create: (_) => StudentClassesCubit(
            student: student,
            repository: FirestoreMembershipRepository(),
          ),
        ),
      ],
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const AppText('Sunday school'),
            actions: [
              const LanguagePickerButton(),
              EditProfileButton(uid: student.uid),
              IconButton(
                onPressed: () => context.read<AuthCubit>().signOut(),
                icon: const Icon(Icons.logout),
                tooltip: AppText.translate(context, 'Sign out'),
              ),
            ],
            bottom: TabBar(
              tabs: [
                Tab(text: AppText.translate(context, 'Attendance')),
                Tab(text: AppText.translate(context, 'Classes')),
              ],
            ),
          ),
          body: const TabBarView(
            children: [_AttendanceTab(), StudentClassesTab()],
          ),
        ),
      ),
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudentAttendanceCubit, StudentAttendanceState>(
      builder: (context, state) {
        switch (state.status) {
          case StudentLoadStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case StudentLoadStatus.failure:
            return Center(child: AppText(state.errorMessage!));
          case StudentLoadStatus.loaded:
            if (state.records.isEmpty) {
              return const Center(child: AppText('No attendance recorded yet.'));
            }
            return Column(
              children: [
                AttendanceSummaryCard(
                  stats: state.stats,
                  subtitle: Localizations.localeOf(context).languageCode == 'ar'
                      ? '${state.records.length} اجتماعات'
                      : '${state.records.length} sessions',
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: state.records.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final r = state.records[index];
                      return ListTile(
                        leading: AttendanceStatusIcon(r.status),
                        title: AppText(r.className.isEmpty ? 'Class' : r.className),
                        subtitle: AppText(r.date),
                        trailing: AppText(r.status.label),
                      );
                    },
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}
