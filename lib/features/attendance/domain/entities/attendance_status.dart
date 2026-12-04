enum AttendanceStatus {
  present,
  absent,
  late;

  String get label => switch (this) {
    AttendanceStatus.present => 'حضور',
    AttendanceStatus.absent => 'غايب',
    AttendanceStatus.late => 'متاخر',
  };

  static AttendanceStatus? fromString(String? value) =>
      values.where((s) => s.name == value).firstOrNull;
}
/// عدّاد (حاضر / متأخر / غايب) + نسبة الغياب
class AttendanceStats {
  const AttendanceStats({
    this.presentCount = 0,
    this.lateCount = 0,
    this.absentCount = 0,
  });

  factory AttendanceStats.fromStatuses(Iterable<AttendanceStatus> statuses) {
    var p = 0, l = 0, a = 0;
    for (final s in statuses) {
      switch (s) {
        case AttendanceStatus.present:
          p++;
        case AttendanceStatus.late:
          l++;
        case AttendanceStatus.absent:
          a++;
      }
    }
    return AttendanceStats(presentCount: p, lateCount: l, absentCount: a);
  }

  final int presentCount;
  final int lateCount;
  final int absentCount;

  int get total => presentCount + lateCount + absentCount;

  /// المتأخر مش بيتحسب غياب
  double get absenceRate => total == 0 ? 0 : absentCount / total;

  int get absencePercent => (absenceRate * 100).round();
}