import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../classes/presentation/cubit/classes_state.dart';
import '../../data/datasources/attendance_remote_data_source.dart';
import '../../../membership/presentation/widgets/edit_profile_button.dart';
import '../../../membership/presentation/pages/class_students_page.dart';
import '../../../membership/presentation/pages/join_requests_page.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../cubit/teacher_classes_cubit.dart';
import 'attendance_page.dart';

class TeacherHomePage extends StatelessWidget {
  const TeacherHomePage({super.key, required this.teacherId});

  final String teacherId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TeacherClassesCubit(
        teacherId: teacherId,
        repository: AttendanceRepositoryImpl(
          FirestoreAttendanceRemoteDataSource(),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My classes'),
          actions: [
            EditProfileButton(uid: teacherId),
            IconButton(
              onPressed: () => context.read<AuthCubit>().signOut(),
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
            ),
          ],
        ),
        body: BlocBuilder<TeacherClassesCubit, ClassesState>(
          builder: (context, state) {
            switch (state.status) {
              case ClassesStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case ClassesStatus.failure:
                return const Center(
                  child: Text('Could not load your classes.'),
                );
              case ClassesStatus.loaded:
                if (state.classes.isEmpty) {
                  return const Center(
                    child: Text('No classes assigned to you yet.'),
                  );
                }
                return ListView.separated(
                  itemCount: state.classes.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = state.classes[index];
                    return ListTile(
                      title: Text(c.name),
                      subtitle: Text(
                        '${c.studentIds.length} ${UserRole.student.label}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          final page = action == 'students'
                              ? ClassStudentsPage(
                                  classId: c.id,
                                  className: c.name,
                                )
                              : JoinRequestsPage(
                                  classId: c.id,
                                  className: c.name,
                                );
                          Navigator.of(
                            context,
                          ).push(MaterialPageRoute<void>(builder: (_) => page));
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'students',
                            child: Text('Manage students'),
                          ),
                          PopupMenuItem(
                            value: 'requests',
                            child: Text('Join requests'),
                          ),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AttendancePage(
                            schoolClass: c,
                            teacherId: teacherId,
                          ),
                        ),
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
