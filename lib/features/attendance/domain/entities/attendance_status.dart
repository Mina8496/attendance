import 'package:attendance/core/l10n/app_language.dart';

enum AttendanceStatus {
  present,
  absent,
  late;

  String get label {
    final arabic = AppLanguage.instance.locale.value.languageCode == 'ar';
    return switch (this) {
      AttendanceStatus.present => arabic ? 'حاضر' : 'Present',
      AttendanceStatus.absent => arabic ? 'غائب' : 'Absent',
      AttendanceStatus.late => arabic ? 'متأخر' : 'Late',
    };
  }

  static AttendanceStatus? fromString(String? value) =>
      values.where((s) => s.name == value).firstOrNull;
}
