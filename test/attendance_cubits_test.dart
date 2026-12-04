import 'dart:async';

import 'package:attendance/features/attendance/domain/entities/attendance_sheet.dart';
import 'package:attendance/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendance/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:attendance/features/attendance/presentation/cubit/attendance_cubit.dart';
import 'package:attendance/features/attendance/presentation/cubit/attendance_state.dart';
import 'package:attendance/features/attendance/presentation/cubit/teacher_classes_cubit.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/classes/domain/entities/school_class.dart';
import 'package:attendance/features/classes/presentation/cubit/classes_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAttendanceRepository implements AttendanceRepository {
  final classesController = StreamController<List<SchoolClass>>.broadcast();
  final sheets = <String, AttendanceSheet>{};
  final requestedDates = <String>[];
  AttendanceSheet? saved;
  bool failLoad = false;
  bool failSave = false;

  List<AppUser> students = const [
    AppUser(uid: 's1', displayName: 'A', role: UserRole.student),
    AppUser(uid: 's2', displayName: 'B', role: UserRole.student),
  ];

  @override
  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId) =>
      classesController.stream;

  @override
  Future<List<AppUser>> getStudents(List<String> studentIds) async => students;

  @override
  Future<AttendanceSheet?> getSheet(String classId, String date) async {
    requestedDates.add(date);
    if (failLoad) throw Exception('boom');
    return sheets['${classId}_$date'];
  }

  @override
  Future<void> saveSheet(AttendanceSheet sheet) async {
    if (failSave) throw Exception('boom');
    saved = sheet;
  }
}

Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  const schoolClass = SchoolClass(
    id: 'c1',
    name: '3/B',
    studentIds: ['s1', 's2'],
  );

  test('dateKey pads month and day', () {
    expect(dateKey(DateTime(2026, 12, 3)), '2026-12-03');
    expect(dateKey(DateTime(2026, 1, 15)), '2026-01-15');
  });

  group('AttendanceCubit', () {
    late _FakeAttendanceRepository repo;
    late AttendanceCubit cubit;

    setUp(() => repo = _FakeAttendanceRepository());

    tearDown(() async {
      await cubit.close();
      await repo.classesController.close();
    });

    AttendanceCubit build() => AttendanceCubit(
      schoolClass: schoolClass,
      teacherId: 't1',
      repository: repo,
      today: DateTime(2026, 12, 3),
    );

    test('loads students with no marks when nothing was recorded', () async {
      cubit = build();
      await _pump();

      expect(cubit.state.loadStatus, AttendanceLoadStatus.ready);
      expect(cubit.state.students.length, 2);
      expect(cubit.state.marks, isEmpty);
      expect(cubit.state.alreadyRecorded, false);
    });

    test('loads an existing sheet for the day', () async {
      repo.sheets['c1_2026-12-03'] = const AttendanceSheet(
        classId: 'c1',
        date: '2026-12-03',
        takenBy: 't1',
        records: {'s1': AttendanceStatus.absent},
      );
      cubit = build();
      await _pump();

      expect(cubit.state.marks, {'s1': AttendanceStatus.absent});
      expect(cubit.state.alreadyRecorded, true);
    });

    test('load failure moves to the failure state', () async {
      repo.failLoad = true;
      cubit = build();
      await _pump();

      expect(cubit.state.loadStatus, AttendanceLoadStatus.failure);
    });

    test('save is blocked until every student is marked', () async {
      cubit = build();
      await _pump();

      cubit.mark('s1', AttendanceStatus.present);
      await cubit.save();

      expect(repo.saved, isNull);
      expect(cubit.state.errorMessage, 'Mark every student first (1 left).');
    });

    test('save sends one sheet with the right id and records', () async {
      cubit = build();
      await _pump();

      cubit.markAll(AttendanceStatus.present);
      cubit.mark('s2', AttendanceStatus.late);
      await cubit.save();

      expect(repo.saved!.id, 'c1_2026-12-03');
      expect(repo.saved!.takenBy, 't1');
      expect(repo.saved!.records, {
        's1': AttendanceStatus.present,
        's2': AttendanceStatus.late,
      });
      expect(cubit.state.successMessage, 'Attendance saved.');
      expect(cubit.state.alreadyRecorded, true);
      expect(cubit.state.isSaving, false);
    });

    test('save failure sets an error and stops saving', () async {
      repo.failSave = true;
      cubit = build();
      await _pump();

      cubit.markAll(AttendanceStatus.present);
      await cubit.save();

      expect(
        cubit.state.errorMessage,
        'Could not save attendance. Please try again.',
      );
      expect(cubit.state.isSaving, false);
    });

    test('changeDate loads the sheet of the new day', () async {
      cubit = build();
      await _pump();

      await cubit.changeDate(DateTime(2026, 11, 26));

      expect(repo.requestedDates, ['2026-12-03', '2026-11-26']);
      expect(cubit.state.date, DateTime(2026, 11, 26));
    });
  });

  test('TeacherClassesCubit loads the teacher classes', () async {
    final repo = _FakeAttendanceRepository();
    final cubit = TeacherClassesCubit(teacherId: 't1', repository: repo);

    repo.classesController.add([schoolClass]);
    await _pump();

    expect(cubit.state.status, ClassesStatus.loaded);
    expect(cubit.state.classes.single.name, '3/B');

    await cubit.close();
    await repo.classesController.close();
  });
}