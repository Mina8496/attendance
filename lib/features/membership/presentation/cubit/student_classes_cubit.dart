import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/repositories/membership_repository.dart';
import 'load_status.dart';
import 'student_classes_state.dart';

/// أقصى عدد فصول يقدر الحساب الجديد (pending) يطلبها وهو مستني القبول
const kMaxPendingRequests = 2;

typedef _Data = ({List<SchoolClass> classes, Set<String> requested});

class StudentClassesCubit extends Cubit<StudentClassesState> {
  StudentClassesCubit({
    required this.student,
    required MembershipRepository repository,
    this.maxRequests,
  }) : _repository = repository,
       super(const StudentClassesState()) {
    _subscription =
        Rx.combineLatest2<List<SchoolClass>, Set<String>, _Data>(
          repository.watchAllClasses(),
          repository.watchMyRequestedClassIds(student.uid),
          (c, r) => (classes: c, requested: r),
        ).listen(
          _onData,
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Student classes error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                loadStatus: LoadStatus.failure,
                errorMessage: 'Could not load classes. Please try again.',
              ),
            );
          },
        );
  }

  final AppUser student;

  /// لو محدد: أقصى عدد طلبات معلّقة (بنستخدمه للحساب الجديد pending بس)
  final int? maxRequests;
  final MembershipRepository _repository;
  late final StreamSubscription<_Data> _subscription;

  void _onData(_Data data) {
    ClassMembership membershipOf(SchoolClass c) {
      if (c.studentIds.contains(student.uid)) return ClassMembership.member;
      if (data.requested.contains(c.id)) return ClassMembership.requested;
      return ClassMembership.none;
    }

    emit(
      state.copyWith(
        loadStatus: LoadStatus.ready,
        items: [
          for (final c in data.classes)
            StudentClassItem(schoolClass: c, membership: membershipOf(c)),
        ],
        clearError: true,
      ),
    );
  }

  Future<void> requestToJoin(SchoolClass schoolClass) async {
    final max = maxRequests;
    if (max != null && state.requestedCount >= max) {
      emit(state.copyWith(clearError: true));
      emit(
        state.copyWith(
          errorMessage:
              'You can request up to $max classes while waiting for approval.',
        ),
      );
      return;
    }
    await _run(
      () =>
          _repository.requestToJoin(schoolClass: schoolClass, student: student),
    );
  }

  Future<void> cancelRequest(String classId) =>
      _run(() => _repository.removeRequest(classId, student.uid));

  Future<void> _run(Future<void> Function() action) async {
    emit(state.copyWith(clearError: true));
    try {
      await action();
    } catch (error, stackTrace) {
      developer.log('Class request error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not send the request. Please try again.',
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