import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/attendance_status.dart';

enum AttendanceLoadStatus { loading, ready, failure }

class AttendanceState {
  const AttendanceState({
    required this.date,
    this.loadStatus = AttendanceLoadStatus.loading,
    this.students = const [],
    this.marks = const {},
    this.alreadyRecorded = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  final DateTime date;
  final AttendanceLoadStatus loadStatus;
  final List<AppUser> students;

  /// uid المخدوم ← حالته (اللي مش موجود لسه ما اتعلّمش)
  final Map<String, AttendanceStatus> marks;

  /// فيه تسجيل قديم للفصل واليوم ده (الحفظ هيعدّله)
  final bool alreadyRecorded;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  AttendanceState copyWith({
    DateTime? date,
    AttendanceLoadStatus? loadStatus,
    List<AppUser>? students,
    Map<String, AttendanceStatus>? marks,
    bool? alreadyRecorded,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false, // يمسح القديم، ويسيب الجديد لو اتبعت
  }) {
    return AttendanceState(
      date: date ?? this.date,
      loadStatus: loadStatus ?? this.loadStatus,
      students: students ?? this.students,
      marks: marks ?? this.marks,
      alreadyRecorded: alreadyRecorded ?? this.alreadyRecorded,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearMessages
          ? errorMessage
          : errorMessage ?? this.errorMessage,
      successMessage: clearMessages
          ? successMessage
          : successMessage ?? this.successMessage,
    );
  }
}