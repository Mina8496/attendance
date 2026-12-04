import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/student_attendance_repository.dart';
import 'student_attendance_state.dart';

class StudentAttendanceCubit extends Cubit<StudentAttendanceState> {
  StudentAttendanceCubit({
    required String studentId,
    required StudentAttendanceRepository repository,
  }) : super(const StudentAttendanceState()) {
    _subscription = repository
        .watchRecords(studentId)
        .listen(
          (records) => emit(
            state.copyWith(
              status: StudentLoadStatus.loaded,
              records: records,
              clearError: true,
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Student attendance error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                status: StudentLoadStatus.failure,
                errorMessage: 'Could not load your attendance.',
              ),
            );
          },
        );
  }

  late final StreamSubscription<List<StudentAttendanceRecord>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}