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
