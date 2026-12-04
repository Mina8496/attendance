import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../classes/domain/entities/school_class.dart';
import '../../../classes/presentation/cubit/classes_state.dart';
import '../../domain/repositories/attendance_repository.dart';

class TeacherClassesCubit extends Cubit<ClassesState> {
  TeacherClassesCubit({
    required String teacherId,
    required AttendanceRepository repository,
  }) : super(const ClassesState()) {
    _subscription = repository
        .watchTeacherClasses(teacherId)
        .listen(
          (classes) => emit(
            state.copyWith(
              status: ClassesStatus.loaded,
              classes: classes,
              clearError: true,
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Teacher classes error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                status: ClassesStatus.failure,
                errorMessage: 'Could not load your classes. Please try again.',
              ),
            );
          },
        );
  }

  late final StreamSubscription<List<SchoolClass>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}