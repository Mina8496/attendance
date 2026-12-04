import '../../../attendance/domain/entities/attendance_stats.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/entities/class_report.dart';

enum ReportsStatus { loading, ready, failure }

class ReportsState {
  const ReportsState({
    required this.from,
    required this.to,
    this.status = ReportsStatus.loading,
    this.classes = const [],
    this.selectedClassId,
    this.isLoadingReport = false,
    this.sessions = 0,
    this.totals = const AttendanceStats(),
    this.rows = const [],
    this.errorMessage,
  });

  final DateTime from;
  final DateTime to;
  final ReportsStatus status;
  final List<SchoolClass> classes;
  final String? selectedClassId;
  final bool isLoadingReport;
  final int sessions;
  final AttendanceStats totals;
  final List<ReportRow> rows;
  final String? errorMessage;

  ReportsState copyWith({
    DateTime? from,
    DateTime? to,
    ReportsStatus? status,
    List<SchoolClass>? classes,
    String? selectedClassId,
    bool? isLoadingReport,
    int? sessions,
    AttendanceStats? totals,
    List<ReportRow>? rows,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReportsState(
      from: from ?? this.from,
      to: to ?? this.to,
      status: status ?? this.status,
      classes: classes ?? this.classes,
      selectedClassId: selectedClassId ?? this.selectedClassId,
      isLoadingReport: isLoadingReport ?? this.isLoadingReport,
      sessions: sessions ?? this.sessions,
      totals: totals ?? this.totals,
      rows: rows ?? this.rows,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}