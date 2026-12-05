import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/firestore_membership_repository.dart';
import '../cubit/class_students_cubit.dart';
import '../cubit/class_students_state.dart';
import '../cubit/load_status.dart';
import '../widgets/student_form_dialog.dart';

/// الخادم يضيف أو يشيل أي مخدوم من فصله، ويضيف مخدوم من غير حساب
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
    return BlocProvider(
      create: (_) => ClassStudentsCubit(
        classId: classId,
        repository: FirestoreMembershipRepository(),
      ),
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
    return BlocListener<ClassStudentsCubit, ClassStudentsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(className),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add),
              tooltip: 'Add student without account',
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
                return const Center(child: Text('Could not load students.'));
              case LoadStatus.ready:
                final schoolClass = state.schoolClass;
                if (schoolClass == null) {
                  return const Center(
                    child: Text('This class is not available.'),
                  );
                }
                // الخادم بيشوف أعضاء فصله بس (الانضمام بيتم بطلبات الانضمام)
                final visible = state.visibleStudents
                    .where((s) => schoolClass.studentIds.contains(s.uid))
                    .toList();
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        onChanged: context.read<ClassStudentsCubit>().setQuery,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search by name, email or phone',
                        ),
                      ),
                    ),
                    Expanded(
                      child: visible.isEmpty
                          ? const Center(child: Text('No students found.'))
                          : ListView.builder(
                              itemCount: visible.length,
                              itemBuilder: (context, index) {
                                final student = visible[index];
                                return CheckboxListTile(
                                  value: schoolClass.studentIds.contains(
                                    student.uid,
                                  ),
                                  onChanged: (value) => context
                                      .read<ClassStudentsCubit>()
                                      .setStudent(student.uid, value ?? false),
                                  title: Text(student.displayName ?? 'No name'),
                                  subtitle: Text(student.contact),
                                  secondary: IconButton(
                                    icon: const Icon(Icons.edit),
                                    tooltip: 'Edit',
                                    onPressed: () => showStudentFormDialog(
                                      context,
                                      editing: student,
                                    ),
                                  ),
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
