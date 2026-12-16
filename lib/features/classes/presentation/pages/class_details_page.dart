import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:attendance/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../admin/data/repositories/users_admin_repository_impl.dart';
import '../../../attendance/presentation/pages/attendance_page.dart';
import '../../../auth/data/datasources/users_remote_data_source.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../membership/presentation/pages/join_requests_page.dart';
import '../../../membership/presentation/pages/link_requests_page.dart';
import '../../../membership/presentation/widgets/confirm_remove_dialog.dart';
import '../../../membership/presentation/widgets/link_student_dialog.dart';
import '../../../membership/presentation/widgets/student_form_dialog.dart';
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
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: BlocBuilder<ClassDetailsCubit, ClassDetailsState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: AppText(state.schoolClass?.name ?? 'Class')),
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey(state.status),
                child: _body(context, state),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, ClassDetailsState state) {
    switch (state.status) {
      case ClassDetailsStatus.loading:
        return const LoadingView();
      case ClassDetailsStatus.failure:
        return const ErrorView(message: 'Could not load the class.');
      case ClassDetailsStatus.notFound:
        return const EmptyView(
          icon: Icons.search_off,
          title: 'This class no longer exists',
        );
      case ClassDetailsStatus.loaded:
        return _ClassBody(classId: classId, state: state);
    }
  }
}

/// محتوى الفصل: كارت فيه الأزرار، وبعده أعضاء الفصل أو إضافة ناس.
/// وضع العرض (Members / Add people) حالة شاشة بسيطة فمحطوطة في State عادي.
class _ClassBody extends StatefulWidget {
  const _ClassBody({required this.classId, required this.state});

  final String classId;
  final ClassDetailsState state;

  @override
  State<_ClassBody> createState() => _ClassBodyState();
}

class _ClassBodyState extends State<_ClassBody> {
  bool _addMode = false;

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final schoolClass = state.schoolClass!;
    final cubit = context.read<ClassDetailsCubit>();

    final teacherCount = state.teachers
        .where((u) => schoolClass.teacherIds.contains(u.uid))
        .length;
    final studentCount = state.students
        .where((u) => schoolClass.studentIds.contains(u.uid))
        .length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        AnimatedAppear(
          child: _ClassHeader(
            name: schoolClass.name,
            summary: Localizations.localeOf(context).languageCode == 'ar'
                ? '$teacherCount خادم • $studentCount مخدوم'
                : '$teacherCount teachers • $studentCount students',
            onTakeAttendance: () {
              final adminId = context.read<AuthCubit>().state.user?.uid;
              if (adminId == null) return;
              _push(
                AttendancePage(schoolClass: schoolClass, teacherId: adminId),
              );
            },
            onJoinRequests: () => _push(
              JoinRequestsPage(
                classId: schoolClass.id,
                className: schoolClass.name,
                canAssignTeacher: true,
              ),
            ),
            onLinkRequests: () => _push(
              LinkRequestsPage(
                classId: schoolClass.id,
                className: schoolClass.name,
              ),
            ),
            onAddStudent: () =>
                showStudentFormDialog(context, classId: widget.classId),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.groups),
                label: AppText('Members'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.person_add_alt),
                label: AppText('Add people'),
              ),
            ],
            selected: {_addMode},
            onSelectionChanged: (selection) =>
                setState(() => _addMode = selection.first),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Column(
            key: ValueKey(_addMode),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MembersSection(
                title: UserRole.teacher.label,
                users: state.teachers,
                selectedIds: schoolClass.teacherIds,
                addMode: _addMode,
                onChanged: cubit.setTeacher,
              ),
              _MembersSection(
                title: UserRole.student.label,
                users: state.students,
                selectedIds: schoolClass.studentIds,
                addMode: _addMode,
                onChanged: cubit.setStudent,
                onEdit: (user) => showStudentFormDialog(
                  context,
                  classId: widget.classId,
                  editing: user,
                ),
                onLink: (user) => showLinkStudentDialog(context, user),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// كارت أعلى الصفحة: اسم الفصل، العدد، والأزرار الرئيسية بأسمائها
class _ClassHeader extends StatelessWidget {
  const _ClassHeader({
    required this.name,
    required this.summary,
    required this.onTakeAttendance,
    required this.onJoinRequests,
    required this.onLinkRequests,
    required this.onAddStudent,
  });

  final String name;
  final String summary;
  final VoidCallback onTakeAttendance;
  final VoidCallback onJoinRequests;
  final VoidCallback onLinkRequests;
  final VoidCallback onAddStudent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(name, style: text.headlineSmall),
            const SizedBox(height: 4),
            AppText(
              summary,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTakeAttendance,
                icon: const Icon(Icons.fact_check),
                label: const AppText('Take attendance'),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onJoinRequests,
                  icon: const Icon(Icons.how_to_reg),
                  label: const AppText('Join requests'),
                ),
                OutlinedButton.icon(
                  onPressed: onLinkRequests,
                  icon: const Icon(Icons.link),
                  label: const AppText('Link requests'),
                ),
                OutlinedButton.icon(
                  onPressed: onAddStudent,
                  icon: const Icon(Icons.person_add),
                  label: const AppText('Add student (no account)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _MemberAction { edit, link, remove }

class _MembersSection extends StatelessWidget {
  const _MembersSection({
    required this.title,
    required this.users,
    required this.selectedIds,
    required this.addMode,
    required this.onChanged,
    this.onEdit,
    this.onLink,
  });

  final String title;
  final List<AppUser> users;
  final List<String> selectedIds;

  /// false = أعضاء الفصل (بقايمة ⋮)، true = اللي مش في الفصل (بزرار Add)
  final bool addMode;
  final void Function(String uid, bool assigned) onChanged;

  /// تعديل وربط: للمخدومين بس (والربط للمخدوم من غير حساب بس)
  final void Function(AppUser user)? onEdit;
  final void Function(AppUser user)? onLink;

  Future<void> _onAction(
    BuildContext context,
    _MemberAction action,
    AppUser user,
  ) async {
    switch (action) {
      case _MemberAction.edit:
        onEdit?.call(user);
      case _MemberAction.link:
        onLink?.call(user);
      case _MemberAction.remove:
        {
          final ok = await confirmRemoveFromClass(
            context,
            name: user.displayName ?? AppText.translate(context, 'This user'),
            hasAccount: user.hasAccount,
          );
          if (ok) onChanged(user.uid, false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final members = users.where((u) => selectedIds.contains(u.uid)).toList();
    final others = users.where((u) => !selectedIds.contains(u.uid)).toList();
    final visible = addMode ? others : members;

    final String emptyMessage;
    if (!addMode) {
      emptyMessage = 'No one in this class yet.';
    } else if (users.isEmpty) {
      emptyMessage =
          'No users with this role yet. Assign roles from the Users screen.';
    } else {
      emptyMessage = 'Everyone with this role is already in this class.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Row(
            children: [
              AppText(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AppText(
                  '${members.length}',
                  style: TextStyle(
                    color: scheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AppText(
              emptyMessage,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        for (final (index, user) in visible.indexed)
          AnimatedAppear(
            index: index,
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: UserAvatar(name: user.displayName),
                title: AppText(user.displayName ?? 'No name'),
                subtitle: AppText(user.contact),
                trailing: addMode
                    ? FilledButton.tonal(
                        onPressed: () => onChanged(user.uid, true),
                        child: const AppText('Add'),
                      )
                    : PopupMenuButton<_MemberAction>(
                        tooltip: AppText.translate(context, 'Options'),
                        onSelected: (action) =>
                            _onAction(context, action, user),
                        itemBuilder: (context) => [
                          if (onEdit != null)
                            const PopupMenuItem(
                              value: _MemberAction.edit,
                              child: AppText('Edit details'),
                            ),
                          if (onLink != null && !user.hasAccount)
                            const PopupMenuItem(
                              value: _MemberAction.link,
                              child: AppText('Link to account'),
                            ),
                          const PopupMenuItem(
                            value: _MemberAction.remove,
                            child: AppText('Remove from class'),
                          ),
                        ],
                      ),
              ),
            ),
          ),
      ],
    );
  }
}
