import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_membership_repository.dart';
import '../../data/repositories/firestore_student_records_repository.dart';
import '../cubit/class_students_cubit.dart';
import '../cubit/class_students_state.dart';
import '../cubit/link_requests_cubit.dart';
import '../cubit/link_requests_state.dart';
import '../cubit/load_status.dart';
import '../widgets/confirm_remove_dialog.dart';
import '../widgets/request_link_dialog.dart';
import '../widgets/student_form_dialog.dart';

enum _StudentAction { edit, link, cancelLink, remove }

/// الخادم يشوف أعضاء فصله، يضيف مخدوم من غير حساب، يعدّل بياناتهم،
/// ويطلب ربط المخدوم من غير حساب بحسابه الحقيقي (والمدير يوافق).
class ClassStudentsPage extends StatelessWidget {
  const ClassStudentsPage({
    super.key,
    required this.classId,
    required this.className,
  });

  final String classId;
  final String className;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ClassStudentsCubit(
            classId: classId,
            repository: FirestoreMembershipRepository(),
          ),
        ),
        BlocProvider(
          create: (_) => LinkRequestsCubit(
            classId: classId,
            repository: FirestoreStudentRecordsRepository(),
          ),
        ),
      ],
      child: _View(classId: classId, className: className),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.classId, required this.className});

  final String classId;
  final String className;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ClassStudentsCubit, ClassStudentsState>(
          listenWhen: (previous, current) =>
              previous.errorMessage != current.errorMessage &&
              current.errorMessage != null,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
          },
        ),
        BlocListener<LinkRequestsCubit, LinkRequestsState>(
          listenWhen: (previous, current) =>
              previous.errorMessage != current.errorMessage &&
              current.errorMessage != null,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: AppText(className),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add),
              tooltip: AppText.translate(
                context,
                'Add student without account',
              ),
              onPressed: () => showStudentFormDialog(context, classId: classId),
            ),
          ],
        ),
        body: BlocBuilder<ClassStudentsCubit, ClassStudentsState>(
          builder: (context, state) {
            switch (state.loadStatus) {
              case LoadStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case LoadStatus.failure:
                return const Center(child: AppText('Could not load students.'));
              case LoadStatus.ready:
                final schoolClass = state.schoolClass;
                if (schoolClass == null) {
                  return const Center(
                    child: AppText('This class is not available.'),
                  );
                }
                // الخادم بيشوف أعضاء فصله بس (الانضمام بيتم بطلبات الانضمام)
                final visible = state.visibleStudents
                    .where((s) => schoolClass.studentIds.contains(s.uid))
                    .toList();
                // الحسابات الحقيقية في الفصل ده: اللي ينفع نربط بيهم
                final accounts = state.students
                    .where(
                      (s) =>
                          s.hasAccount &&
                          schoolClass.studentIds.contains(s.uid),
                    )
                    .toList();

                return BlocBuilder<LinkRequestsCubit, LinkRequestsState>(
                  builder: (context, linkState) {
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextField(
                            onChanged: context
                                .read<ClassStudentsCubit>()
                                .setQuery,
                            decoration: InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: AppText.translate(
                                context,
                                'Search by name, email or phone',
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: visible.isEmpty
                              ? const Center(
                                  child: AppText('No students found.'),
                                )
                              : ListView.builder(
                                  itemCount: visible.length,
                                  itemBuilder: (context, index) {
                                    final student = visible[index];
                                    final linkRequest = student.hasAccount
                                        ? null
                                        : linkState.requestFor(student.uid);
                                    return ListTile(
                                      title: AppText(
                                        student.displayName ?? 'No name',
                                      ),
                                      subtitle: AppText(
                                        linkRequest == null
                                            ? student.contact
                                            : '${student.contact}\n'
                                                  'Link requested: ${linkRequest.accountName}',
                                      ),
                                      trailing: PopupMenuButton<_StudentAction>(
                                        tooltip: AppText.translate(
                                          context,
                                          'Options',
                                        ),
                                        onSelected: (action) async {
                                          switch (action) {
                                            case _StudentAction.edit:
                                              showStudentFormDialog(
                                                context,
                                                editing: student,
                                              );
                                            case _StudentAction.link:
                                              showRequestLinkDialog(
                                                context,
                                                cubit: context
                                                    .read<LinkRequestsCubit>(),
                                                record: student,
                                                candidates: accounts,
                                              );
                                            case _StudentAction.cancelLink:
                                              if (linkRequest != null) {
                                                context
                                                    .read<LinkRequestsCubit>()
                                                    .reject(linkRequest);
                                              }
                                            case _StudentAction.remove:
                                              {
                                                final ok =
                                                    await confirmRemoveFromClass(
                                                      context,
                                                      name:
                                                          student.displayName ??
                                                          AppText.translate(
                                                            context,
                                                            'This student',
                                                          ),
                                                      hasAccount:
                                                          student.hasAccount,
                                                    );
                                                if (ok && context.mounted) {
                                                  context
                                                      .read<
                                                        ClassStudentsCubit
                                                      >()
                                                      .setStudent(
                                                        student.uid,
                                                        false,
                                                      );
                                                }
                                              }
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          const PopupMenuItem(
                                            value: _StudentAction.edit,
                                            child: AppText('Edit details'),
                                          ),
                                          if (!student.hasAccount)
                                            linkRequest == null
                                                ? const PopupMenuItem(
                                                    value: _StudentAction.link,
                                                    child: AppText(
                                                      'Request link to an account',
                                                    ),
                                                  )
                                                : const PopupMenuItem(
                                                    value: _StudentAction
                                                        .cancelLink,
                                                    child: AppText(
                                                      'Cancel link request',
                                                    ),
                                                  ),
                                          const PopupMenuItem(
                                            value: _StudentAction.remove,
                                            child: AppText('Remove from class'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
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
