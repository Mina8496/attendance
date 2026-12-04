import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../admin/data/repositories/users_admin_repository_impl.dart';
import '../../../auth/data/datasources/users_remote_data_source.dart';
import '../../../membership/presentation/pages/join_requests_page.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../data/datasources/classes_remote_data_source.dart';
import '../../data/repositories/classes_repository_impl.dart';
import '../cubit/class_details_cubit.dart';
import '../cubit/class_details_state.dart';

class ClassDetailsPage extends StatelessWidget {
  const ClassDetailsPage({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ClassDetailsCubit(
        classId: classId,
        classes: ClassesRepositoryImpl(FirestoreClassesRemoteDataSource()),
        users: UsersAdminRepositoryImpl(FirestoreUsersRemoteDataSource()),
      ),
      child: const _ClassDetailsView(),
    );
  }
}

class _ClassDetailsView extends StatelessWidget {
  const _ClassDetailsView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClassDetailsCubit, ClassDetailsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: BlocBuilder<ClassDetailsCubit, ClassDetailsState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: Text(state.schoolClass?.name ?? 'Class'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.how_to_reg),
                  tooltip: 'Join requests',
                  onPressed: state.schoolClass == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => JoinRequestsPage(
                              classId: state.schoolClass!.id,
                              className: state.schoolClass!.name,
                            ),
                          ),
                        ),
                ),
              ],
            ),
            body: _body(context, state),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, ClassDetailsState state) {
    final schoolClass = state.schoolClass;
    switch (state.status) {
      case ClassDetailsStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case ClassDetailsStatus.failure:
        return const Center(child: Text('Could not load the class.'));
      case ClassDetailsStatus.notFound:
        return const Center(child: Text('This class no longer exists.'));
      case ClassDetailsStatus.loaded:
        final cubit = context.read<ClassDetailsCubit>();
        return ListView(
          children: [
            _MembersSection(
              title: UserRole.teacher.label,
              users: state.teachers,
              selectedIds: schoolClass!.teacherIds,
              onChanged: cubit.setTeacher,
            ),
            const Divider(),
            _MembersSection(
              title: UserRole.student.label,
              users: state.students,
              selectedIds: schoolClass.studentIds,
              onChanged: cubit.setStudent,
            ),
          ],
        );
    }
  }
}

class _MembersSection extends StatelessWidget {
  const _MembersSection({
    required this.title,
    required this.users,
    required this.selectedIds,
    required this.onChanged,
  });

  final String title;
  final List<AppUser> users;
  final List<String> selectedIds;
  final void Function(String uid, bool assigned) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (users.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              'No users with this role yet. Assign roles from the Users screen.',
            ),
          ),
        for (final user in users)
          CheckboxListTile(
            value: selectedIds.contains(user.uid),
            onChanged: (value) => onChanged(user.uid, value ?? false),
            title: Text(user.displayName ?? 'No name'),
            subtitle: Text(user.contact),
          ),
      ],
    );
  }
}
