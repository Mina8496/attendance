import 'package:attendance/features/attendance/domain/entities/attendance_status.dart';
import '../../domain/entities/student_attendance_record.dart';

enum StudentLoadStatus { loading, loaded, failure }

class StudentAttendanceState {
  const StudentAttendanceState({
    this.status = StudentLoadStatus.loading,
    this.records = const [],
    this.errorMessage,
  });

  final StudentLoadStatus status;
  final List<StudentAttendanceRecord> records;
  final String? errorMessage;

  AttendanceStats get stats =>
      AttendanceStats.fromStatuses(records.map((r) => r.status));

  StudentAttendanceState copyWith({
    StudentLoadStatus? status,
    List<StudentAttendanceRecord>? records,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StudentAttendanceState(
      status: status ?? this.status,
      records: records ?? this.records,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}