import 'dart:async';

import 'package:attendance/features/admin/domain/repositories/users_admin_repository.dart';
import 'package:attendance/features/attendance/domain/entities/attendance_sheet.dart';
import 'package:attendance/features/attendance/domain/entities/attendance_stats.dart';
import 'package:attendance/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/classes/domain/entities/school_class.dart';
import 'package:attendance/features/classes/domain/repositories/classes_repository.dart';
import 'package:attendance/features/reports/domain/entities/class_report.dart';
import 'package:attendance/features/reports/domain/repositories/reports_repository.dart';
import 'package:attendance/features/reports/presentation/cubit/reports_cubit.dart';
import 'package:attendance/features/reports/presentation/cubit/reports_state.dart';
import 'package:attendance/features/student/domain/entities/student_attendance_record.dart';
import 'package:attendance/features/student/domain/repositories/student_attendance_repository.dart';
import 'package:attendance/features/student/presentation/cubit/student_attendance_cubit.dart';
import 'package:attendance/features/student/presentation/cubit/student_attendance_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudentRepository implements StudentAttendanceRepository {
  final controller =
      StreamController<List<StudentAttendanceRecord>>.broadcast();

  @override
  Stream<List<StudentAttendanceRecord>> watchRecords(String studentId) =>
      controller.stream;
}

class _FakeClassesRepository implements ClassesRepository {
  _FakeClassesRepository(this.classes);

  final List<SchoolClass> classes;

  @override
  Stream<List<SchoolClass>> watchClasses() => Stream.value(classes);

  @override
  Future<void> createClass(String name) async {}

  @override
  Future<void> renameClass(String id, String name) async {}

  @override
  Future<void> deleteClass(String id) async {}

  @override
  Future<void> setTeacherAssigned(String c, String u, bool a) async {}

  @override
  Future<void> setStudentAssigned(String c, String u, bool a) async {}
}

class _FakeUsersRepository implements UsersAdminRepository {
  _FakeUsersRepository(this.users);

  final List<AppUser> users;

  @override
  Stream<List<AppUser>> watchUsers() => Stream.value(users);

  @override
  Future<void> setRole(String uid, UserRole role) async {}

  @override
  Future<void> setSuspended(String uid, bool suspended) async {}
}

class _FakeReportsRepository implements ReportsRepository {
  _FakeReportsRepository(this.sheets);

  final List<AttendanceSheet> sheets;
  final requests = <String>[];
  bool shouldFail = false;

  @override
  Future<List<AttendanceSheet>> getSheets(
    String classId,
    String from,
    String to,
  ) async {
    requests.add('$classId:$from:$to');
    if (shouldFail) throw Exception('boom');
    return sheets;
  }
}

Future<void> _pump() => Future<void>.delayed(Duration.zero);

const _sheets = [
  AttendanceSheet(
    classId: 'c1',
    date: '2026-11-26',
    takenBy: 't1',
    records: {'s1': AttendanceStatus.present, 's2': AttendanceStatus.absent},
  ),
  AttendanceSheet(
    classId: 'c1',
    date: '2026-12-03',
    takenBy: 't1',
    records: {'s1': AttendanceStatus.absent, 's2': AttendanceStatus.absent},
  ),
];

void main() {
  group('AttendanceStats', () {
    test('counts statuses and computes the absence percent', () {
      final stats = AttendanceStats.fromStatuses(const [
        AttendanceStatus.present,
        AttendanceStatus.late,
        AttendanceStatus.absent,
        AttendanceStatus.absent,
      ]);

      expect(stats.total, 4);
      expect(stats.presentCount, 1);
      expect(stats.lateCount, 1);
      expect(stats.absentCount, 2);
      expect(stats.absencePercent, 50);
    });

    test('empty stats have a 0 percent absence rate', () {
      expect(const AttendanceStats().absencePercent, 0);
    });
  });

  test('ClassReport.fromSheets groups results per student', () {
    final report = ClassReport.fromSheets(_sheets);

    expect(report.sessions, 2);
    expect(report.totals.absentCount, 3);
    expect(report.perStudent['s1']!.presentCount, 1);
    expect(report.perStudent['s2']!.absentCount, 2);
  });

  group('StudentAttendanceCubit', () {
    late _FakeStudentRepository repo;
    late StudentAttendanceCubit cubit;

    setUp(() {
      repo = _FakeStudentRepository();
      cubit = StudentAttendanceCubit(studentId: 's1', repository: repo);
    });

    tearDown(() async {
      await cubit.close();
      await repo.controller.close();
    });

    test('loads records and computes the stats', () async {
      repo.controller.add(const [
        StudentAttendanceRecord(
          classId: 'c1',
          className: '3/B',
          date: '2026-12-03',
          status: AttendanceStatus.absent,
        ),
        StudentAttendanceRecord(
          classId: 'c1',
          className: '3/B',
          date: '2026-11-26',
          status: AttendanceStatus.present,
        ),
      ]);
      await _pump();

      expect(cubit.state.status, StudentLoadStatus.loaded);
      expect(cubit.state.records.length, 2);
      expect(cubit.state.stats.absencePercent, 50);
    });

    test('moves to failure when the stream errors', () async {
      repo.controller.addError(Exception('x'));
      await _pump();

      expect(cubit.state.status, StudentLoadStatus.failure);
    });
  });

  group('ReportsCubit', () {
    const schoolClass = SchoolClass(
      id: 'c1',
      name: '3/B',
      studentIds: ['s1', 's2'],
    );

    late _FakeReportsRepository reports;
    late ReportsCubit cubit;

    setUp(() {
      reports = _FakeReportsRepository(_sheets);
      cubit = ReportsCubit(
        classes: _FakeClassesRepository(const [schoolClass]),
        users: _FakeUsersRepository(const [
          AppUser(uid: 's1', displayName: 'A', role: UserRole.student),
          AppUser(uid: 's2', displayName: 'B', role: UserRole.student),
        ]),
        reports: reports,
        today: DateTime(2026, 12, 3),
      );
    });

    tearDown(() => cubit.close());

    test('loads the classes list', () async {
      await _pump();

      expect(cubit.state.status, ReportsStatus.ready);
      expect(cubit.state.classes.single.id, 'c1');
    });

    test(
      'selectClass builds rows with the most absent student first',
      () async {
        await _pump();
        await cubit.selectClass('c1');

        expect(reports.requests, ['c1:2026-09-04:2026-12-03']);
        expect(cubit.state.sessions, 2);
        expect(cubit.state.totals.absentCount, 3);
        expect(cubit.state.rows.first.uid, 's2'); // غاب 100%
        expect(cubit.state.rows.first.name, 'B');
        expect(cubit.state.rows.last.stats.absencePercent, 50);
      },
    );

    test('setRange reloads the report for the new period', () async {
      await _pump();
      await cubit.selectClass('c1');
      await cubit.setRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30));

      expect(reports.requests.last, 'c1:2026-11-01:2026-11-30');
    });

    test('a failing report sets an error message', () async {
      await _pump();
      reports.shouldFail = true;
      await cubit.selectClass('c1');

      expect(
        cubit.state.errorMessage,
        'Could not load the report. Please try again.',
      );
      expect(cubit.state.isLoadingReport, false);
    });
  });
}
