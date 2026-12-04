import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../entities/attendance_sheet.dart';

abstract class AttendanceRepository {
  /// الفصول اللي الخادم ده مسؤول عنها
  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId);

  /// المخدومين اللي ids بتاعتهم في القايمة
  Future<List<AppUser>> getStudents(List<String> studentIds);

  /// null لو مفيش تسجيل للفصل ده في اليوم ده
  Future<AttendanceSheet?> getSheet(String classId, String date);

  Future<void> saveSheet(AttendanceSheet sheet);
}