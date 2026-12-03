import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../admin/domain/repositories/users_admin_repository.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../domain/entities/school_class.dart';
import '../../domain/repositories/classes_repository.dart';
import 'class_details_state.dart';

typedef _Data = ({List<SchoolClass> classes, List<AppUser> users});

class ClassDetailsCubit extends Cubit<ClassDetailsState> {
  ClassDetailsCubit({
    required this.classId,
    required ClassesRepository classes,
    required UsersAdminRepository users,
  }) : _classes = classes,
       super(const ClassDetailsState()) {
    // بنسمع للفصول وللمستخدمين مع بعض، وأي تغيير في واحد منهم يحدّث الشاشة
    _subscription =
        Rx.combineLatest2<List<SchoolClass>, List<AppUser>, _Data>(
          classes.watchClasses(),
          users.watchUsers(),
          (c, u) => (classes: c, users: u),
        ).listen(
          _onData,
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Class details error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                status: ClassDetailsStatus.failure,
                errorMessage: 'Could not load the class. Please try again.',
              ),
            );
          },
        );
  }

  final String classId;
  final ClassesRepository _classes;
  late final StreamSubscription<_Data> _subscription;

  void _onData(_Data data) {
    final schoolClass = data.classes.where((c) => c.id == classId).firstOrNull;
    emit(
      state.copyWith(
        status: schoolClass == null
            ? ClassDetailsStatus.notFound
            : ClassDetailsStatus.loaded,
        schoolClass: schoolClass,
        teachers: data.users.where((u) => u.role == UserRole.teacher).toList(),
        students: data.users.where((u) => u.role == UserRole.student).toList(),
        clearError: true,
      ),
    );
  }

  Future<void> setTeacher(String uid, bool assigned) =>
      _update(() => _classes.setTeacherAssigned(classId, uid, assigned));

  Future<void> setStudent(String uid, bool assigned) =>
      _update(() => _classes.setStudentAssigned(classId, uid, assigned));

  Future<void> _update(Future<void> Function() action) async {
    emit(state.copyWith(clearError: true));
    try {
      await action();
    } catch (error, stackTrace) {
      developer.log('Update class error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not update the class. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}