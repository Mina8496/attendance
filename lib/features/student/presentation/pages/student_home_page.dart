import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../attendance/presentation/widgets/attendance_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/datasources/student_attendance_remote_data_source.dart';
import '../../data/repositories/student_attendance_repository_impl.dart';
import '../cubit/student_attendance_cubit.dart';
import '../cubit/student_attendance_state.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentAttendanceCubit(
        studentId: studentId,
        repository: StudentAttendanceRepositoryImpl(
          FirestoreStudentAttendanceRemoteDataSource(),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My attendance'),
          actions: [
            IconButton(
              onPressed: () => context.read<AuthCubit>().signOut(),
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
            ),
          ],
        ),
        body: BlocBuilder<StudentAttendanceCubit, StudentAttendanceState>(
          builder: (context, state) {
            switch (state.status) {
              case StudentLoadStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case StudentLoadStatus.failure:
                return Center(child: Text(state.errorMessage!));
              case StudentLoadStatus.loaded:
                if (state.records.isEmpty) {
                  return const Center(
                    child: Text('No attendance recorded yet.'),
                  );
                }
                return Column(
                  children: [
                    AttendanceSummaryCard(
                      stats: state.stats,
                      subtitle: '${state.records.length} sessions',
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
                            title: Text(r.className.isEmpty ? 'Class' : r.className),
                            subtitle: Text(r.date),
                            trailing: Text(r.status.label),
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