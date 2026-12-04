import '../../../attendance/domain/entities/attendance_status.dart';

class StudentAttendanceRecord {
  const StudentAttendanceRecord({
    required this.classId,
    required this.className,
    required this.date,
    required this.status,
  });

  final String classId;
  final String className;
  final String date;
  final AttendanceStatus status;
}