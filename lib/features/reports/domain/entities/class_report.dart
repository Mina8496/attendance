import '../../../attendance/domain/entities/attendance_sheet.dart';
import '../../../attendance/domain/entities/attendance_stats.dart';
import '../../../attendance/domain/entities/attendance_status.dart';

/// تقرير فصل في فترة: عدد الجلسات + إحصائيات كل مخدوم + الإجمالي
class ClassReport {
  const ClassReport({
    required this.sessions,
    required this.totals,
    required this.perStudent,
  });

  factory ClassReport.fromSheets(List<AttendanceSheet> sheets) {
    final byStudent = <String, List<AttendanceStatus>>{};
    final all = <AttendanceStatus>[];

    for (final sheet in sheets) {
      for (final entry in sheet.records.entries) {
        byStudent.putIfAbsent(entry.key, () => []).add(entry.value);
        all.add(entry.value);
      }
    }

    return ClassReport(
      sessions: sheets.length,
      totals: AttendanceStats.fromStatuses(all),
      perStudent: {
        for (final e in byStudent.entries)
          e.key: AttendanceStats.fromStatuses(e.value),
      },
    );
  }

  final int sessions;
  final AttendanceStats totals;
  final Map<String, AttendanceStats> perStudent;
}

/// صف في جدول التقرير
class ReportRow {
  const ReportRow({required this.uid, required this.name, required this.stats});

  final String uid;
  final String name;
  final AttendanceStats stats;
}