import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/repositories/membership_repository.dart';
import 'class_students_state.dart';
import 'load_status.dart';

typedef _Data = ({SchoolClass? schoolClass, List<AppUser> students});

class ClassStudentsCubit extends Cubit<ClassStudentsState> {
  ClassStudentsCubit({
    required this.classId,
    required MembershipRepository repository,
  }) : _repository = repository,
       super(const ClassStudentsState()) {
    _subscription =
        Rx.combineLatest2<SchoolClass?, List<AppUser>, _Data>(
          repository.watchClass(classId),
          repository.watchStudents(),
          (c, s) => (schoolClass: c, students: s),
        ).listen(
          (data) => emit(
            state.copyWith(
              loadStatus: LoadStatus.ready,
              schoolClass: data.schoolClass,
              students: data.students,
              clearError: true,
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Class students error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                loadStatus: LoadStatus.failure,
                errorMessage: 'Could not load students. Please try again.',
              ),
            );
          },
        );
  }

  final String classId;
  final MembershipRepository _repository;
  late final StreamSubscription<_Data> _subscription;

  void setQuery(String query) => emit(state.copyWith(query: query));

  Future<void> setStudent(String uid, bool assigned) async {
    emit(state.copyWith(clearError: true));
    try {
      await _repository.setStudentAssigned(classId, uid, assigned);
    } catch (error, stackTrace) {
      developer.log('Assign student error', error: error, stackTrace: stackTrace);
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