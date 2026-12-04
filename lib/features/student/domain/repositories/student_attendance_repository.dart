import '../entities/student_attendance_record.dart';

abstract class StudentAttendanceRepository {
  /// سجل حضور المخدوم (الأحدث أولًا)
  Stream<List<StudentAttendanceRecord>> watchRecords(String studentId);
}