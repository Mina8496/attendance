import 'attendance_status.dart';

/// تسجيل حضور فصل واحد في يوم واحد
class AttendanceSheet {
  const AttendanceSheet({
    required this.classId,
    required this.date,
    required this.takenBy,
    required this.records,
    this.className = '',
  });

  final String classId;
  final String date; // بالشكل 2026-12-04
  final String takenBy; // uid الخادم
  final Map<String, AttendanceStatus> records; // uid المخدوم ← حالته
  final String className; // اسم الفصل وقت التسجيل (بيتكتب في نسخة المخدوم)

  String get id => '${classId}_$date';
}

/// يحوّل التاريخ لنص ثابت: 2026-12-04
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';