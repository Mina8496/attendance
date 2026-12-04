import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../admin/domain/repositories/users_admin_repository.dart';
import '../../../attendance/domain/entities/attendance_sheet.dart';
import '../../../attendance/domain/entities/attendance_stats.dart';
import '../../../classes/domain/repositories/classes_repository.dart';
import '../../domain/entities/class_report.dart';
import '../../domain/repositories/reports_repository.dart';
import 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit({
    required this._classes,
    required this._users,
    required this._reports,
    DateTime? today,
  }) : super(
         ReportsState(
           from: _daysAgo(today ?? DateTime.now(), 90), // آخر 3 شهور
           to: _dateOnly(today ?? DateTime.now()),
         ),
       ) {
    _init();
  }

  final ClassesRepository _classes;
  final UsersAdminRepository _users;
  final ReportsRepository _reports;

  Map<String, String> _names = {};

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _daysAgo(DateTime d, int n) =>
      DateTime(d.year, d.month, d.day - n);

  Future<void> _init() async {
    try {
      final classes = await _classes.watchClasses().first;
      final users = await _users.watchUsers().first;
      if (isClosed) return;
      _names = {
        for (final u in users) u.uid: u.displayName ?? u.email ?? 'No name',
      };
      emit(state.copyWith(status: ReportsStatus.ready, classes: classes));
    } catch (error, stackTrace) {
      developer.log('Reports init error', error: error, stackTrace: stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ReportsStatus.failure,
          errorMessage: 'Could not load reports. Please try again.',
        ),
      );
    }
  }

  Future<void> selectClass(String classId) {
    emit(
      state.copyWith(
        selectedClassId: classId,
        rows: const [],
        sessions: 0,
        totals: const AttendanceStats(),
      ),
    );
    return _loadReport();
  }

  Future<void> setRange(DateTime from, DateTime to) {
    emit(state.copyWith(from: _dateOnly(from), to: _dateOnly(to)));
    return _loadReport();
  }

  Future<void> _loadReport() async {
    final classId = state.selectedClassId;
    if (classId == null) return;
    final from = state.from;
    final to = state.to;

    emit(state.copyWith(isLoadingReport: true, clearError: true));
    try {
      final sheets = await _reports.getSheets(
        classId,
        dateKey(from),
        dateKey(to),
      );

      // لو المستخدم غيّر الفصل أو الفترة وإحنا مستنيين، نتجاهل النتيجة دي
      if (isClosed ||
          classId != state.selectedClassId ||
          from != state.from ||
          to != state.to) {
        return;
      }

      final report = ClassReport.fromSheets(sheets);
      final schoolClass = state.classes.firstWhere((c) => c.id == classId);
      final ids = {...schoolClass.studentIds, ...report.perStudent.keys};

      final rows = [
        for (final id in ids)
          ReportRow(
            uid: id,
            name: _names[id] ?? 'Unknown',
            stats: report.perStudent[id] ?? const AttendanceStats(),
          ),
      ]..sort(_compareRows);

      emit(
        state.copyWith(
          isLoadingReport: false,
          sessions: report.sessions,
          totals: report.totals,
          rows: rows,
        ),
      );
    } catch (error, stackTrace) {
      developer.log('Report error', error: error, stackTrace: stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoadingReport: false,
          errorMessage: 'Could not load the report. Please try again.',
        ),
      );
    }
  }

  // الأكتر غيابًا فوق، وبعدين بالاسم
  int _compareRows(ReportRow a, ReportRow b) {
    final byRate = b.stats.absenceRate.compareTo(a.stats.absenceRate);
    if (byRate != 0) return byRate;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}