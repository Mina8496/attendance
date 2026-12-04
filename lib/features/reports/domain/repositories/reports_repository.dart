import '../../../attendance/domain/entities/attendance_sheet.dart';

abstract class ReportsRepository {
  /// كل تسجيلات الفصل بين التاريخين (بالشكل 2026-12-04)
  Future<List<AttendanceSheet>> getSheets(
    String classId,
    String from,
    String to,
  );
}