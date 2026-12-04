import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/entities/attendance_sheet.dart';
import '../../domain/entities/attendance_status.dart';
import '../../domain/repositories/attendance_repository.dart';
import 'attendance_state.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit({
    required this.schoolClass,
    required this.teacherId,
    required this._repository,
    DateTime? today,
  }) : super(AttendanceState(date: _dateOnly(today ?? DateTime.now()))) {
    _load();
  }

  final SchoolClass schoolClass;
  final String teacherId;
  final AttendanceRepository _repository;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// بيحمّل المخدومين (مرة واحدة) وتسجيل اليوم المختار (لو موجود)
  Future<void> _load() async {
    final day = state.date;
    try {
      final students = state.students.isEmpty
          ? await _repository.getStudents(schoolClass.studentIds)
          : state.students;
      final sheet = await _repository.getSheet(schoolClass.id, dateKey(day));

      // لو القرار اتغيّر (قفلنا الشاشة أو اخترنا يوم تاني) نتجاهل النتيجة
      if (isClosed || day != state.date) return;

      emit(
        state.copyWith(
          loadStatus: AttendanceLoadStatus.ready,
          students: students,
          marks: _marksFrom(sheet, students),
          alreadyRecorded: sheet != null,
        ),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Load attendance error',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed || day != state.date) return;
      emit(
        state.copyWith(
          loadStatus: AttendanceLoadStatus.failure,
          errorMessage: 'Could not load attendance. Please try again.',
        ),
      );
    }
  }

  Map<String, AttendanceStatus> _marksFrom(
    AttendanceSheet? sheet,
    List<AppUser> students,
  ) {
    if (sheet == null) return {};
    return {for (final s in students) s.uid: ?sheet.records[s.uid]};
  }

  Future<void> retry() {
    emit(
      state.copyWith(
        loadStatus: AttendanceLoadStatus.loading,
        clearMessages: true,
      ),
    );
    return _load();
  }

  Future<void> changeDate(DateTime date) {
    final day = _dateOnly(date);
    if (day == state.date) return Future.value();
    emit(
      state.copyWith(
        date: day,
        loadStatus: AttendanceLoadStatus.loading,
        marks: {},
        alreadyRecorded: false,
        clearMessages: true,
      ),
    );
    return _load();
  }

  void mark(String studentId, AttendanceStatus status) {
    emit(
      state.copyWith(
        marks: {...state.marks, studentId: status},
        clearMessages: true,
      ),
    );
  }

  void markAll(AttendanceStatus status) {
    emit(
      state.copyWith(
        marks: {for (final s in state.students) s.uid: status},
        clearMessages: true,
      ),
    );
  }

  Future<void> save() async {
    if (state.isSaving || state.students.isEmpty) return;

    final missing = state.students
        .where((s) => !state.marks.containsKey(s.uid))
        .length;
    if (missing > 0) {
      emit(state.copyWith(clearMessages: true));
      emit(
        state.copyWith(
          errorMessage: 'Mark every student first ($missing left).',
        ),
      );
      return;
    }

    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      await _repository.saveSheet(
        AttendanceSheet(
          classId: schoolClass.id,
          className: schoolClass.name,
          date: dateKey(state.date),
          takenBy: teacherId,
          records: Map.of(state.marks),
        ),
      );
      emit(
        state.copyWith(
          isSaving: false,
          alreadyRecorded: true,
          successMessage: 'Attendance saved.',
        ),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Save attendance error',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Could not save attendance. Please try again.',
        ),
      );
    }
  }
}
