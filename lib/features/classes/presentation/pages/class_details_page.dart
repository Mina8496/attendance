import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../admin/data/repositories/users_admin_repository_impl.dart';
import '../../../auth/data/datasources/users_remote_data_source.dart';
import '../../../membership/presentation/pages/join_requests_page.dart';
import '../../../membership/presentation/widgets/link_student_dialog.dart';
import '../../../membership/presentation/widgets/student_form_dialog.dart';
import '../../../membership/presentation/pages/link_requests_page.dart';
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
      child: _ClassDetailsView(classId: classId),
    );
  }
}

class _ClassDetailsView extends StatelessWidget {
  const _ClassDetailsView({required this.classId});

  final String classId;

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
                  icon: const Icon(Icons.link),
                  tooltip: 'Link requests',
                  onPressed: state.schoolClass == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LinkRequestsPage(
                              classId: state.schoolClass!.id,
                              className: state.schoolClass!.name,
                            ),
                          ),
                        ),
                ),
                IconButton(
                  icon: const Icon(Icons.person_add),
                  tooltip: 'Add student without account',
                  onPressed: state.schoolClass == null
                      ? null
                      : () => showStudentFormDialog(context, classId: classId),
                ),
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
                              canAssignTeacher: true,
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
    switch (state.status) {
      case ClassDetailsStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case ClassDetailsStatus.failure:
        return const Center(child: Text('Could not load the class.'));
      case ClassDetailsStatus.notFound:
        return const Center(child: Text('This class no longer exists.'));
      case ClassDetailsStatus.loaded:
        return _ClassBody(classId: classId, state: state);
    }
  }
}

/// محتوى الفصل: أعضاء الفصل بس، ومفتاح لعرض كل المستخدمين (للإضافة).
/// المفتاح حالة شاشة بسيطة فمحطوط في State عادي.
class _ClassBody extends StatefulWidget {
  const _ClassBody({required this.classId, required this.state});

  final String classId;
  final ClassDetailsState state;

  @override
  State<_ClassBody> createState() => _ClassBodyState();
}

class _ClassBodyState extends State<_ClassBody> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final schoolClass = state.schoolClass!;
    final cubit = context.read<ClassDetailsCubit>();

    return ListView(
      children: [
        SwitchListTile(
          title: const Text('Add or remove people'),
          subtitle: const Text('Turn on to see all users'),
          value: _showAll,
          onChanged: (value) => setState(() => _showAll = value),
        ),
        const Divider(height: 1),
        _MembersSection(
          title: UserRole.teacher.label,
          users: state.teachers,
          selectedIds: schoolClass.teacherIds,
          showAll: _showAll,
          onChanged: cubit.setTeacher,
        ),
        const Divider(),
        _MembersSection(
          title: UserRole.student.label,
          users: state.students,
          selectedIds: schoolClass.studentIds,
          showAll: _showAll,
          onChanged: cubit.setStudent,
          onEdit: (user) => showStudentFormDialog(
            context,
            classId: widget.classId,
            editing: user,
          ),
          onLink: (user) => showLinkStudentDialog(context, user),
        ),
      ],
    );
  }
}

class _MembersSection extends StatelessWidget {
  const _MembersSection({
    required this.title,
    required this.users,
    required this.selectedIds,
    required this.showAll,
    required this.onChanged,
    this.onEdit,
    this.onLink,
  });

  final String title;
  final List<AppUser> users;
  final List<String> selectedIds;

  /// false = أعضاء الفصل بس، true = كل المستخدمين بالدور ده (للإضافة)
  final bool showAll;
  final void Function(String uid, bool assigned) onChanged;

  /// تعديل وربط: بيظهروا للمخدوم من غير حساب بس
  final void Function(AppUser user)? onEdit;
  final void Function(AppUser user)? onLink;

  @override
  Widget build(BuildContext context) {
    final members = users.where((u) => selectedIds.contains(u.uid)).toList();
    final visible = showAll ? users : members;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            '$title (${members.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              showAll
                  ? 'No users with this role yet. Assign roles from the Users screen.'
                  : 'No one in this class yet.',
            ),
          ),
        for (final user in visible)
          CheckboxListTile(
            value: selectedIds.contains(user.uid),
            onChanged: (value) => onChanged(user.uid, value ?? false),
            title: Text(user.displayName ?? 'No name'),
            subtitle: Text(user.contact),
            secondary: onEdit == null && onLink == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onEdit != null)
                        IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Edit',
                          onPressed: () => onEdit?.call(user),
                        ),
                      if (onLink != null && !user.hasAccount)
                        IconButton(
                          icon: const Icon(Icons.link),
                          tooltip: 'Link to account',
                          onPressed: () => onLink?.call(user),
                        ),
                    ],
                  ),
          ),
      ],
    );
  }
}
