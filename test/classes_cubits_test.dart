import 'dart:async';

import 'package:attendance/features/admin/domain/repositories/users_admin_repository.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/classes/domain/entities/school_class.dart';
import 'package:attendance/features/classes/domain/repositories/classes_repository.dart';
import 'package:attendance/features/classes/presentation/cubit/class_details_cubit.dart';
import 'package:attendance/features/classes/presentation/cubit/class_details_state.dart';
import 'package:attendance/features/classes/presentation/cubit/classes_cubit.dart';
import 'package:attendance/features/classes/presentation/cubit/classes_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeClassesRepository implements ClassesRepository {
  final controller = StreamController<List<SchoolClass>>.broadcast();
  final calls = <String>[];
  bool shouldFail = false;

  Future<void> _record(String call) async {
    if (shouldFail) throw Exception('boom');
    calls.add(call);
  }

  @override
  Stream<List<SchoolClass>> watchClasses() => controller.stream;

  @override
  Future<void> createClass(String name) => _record('create:$name');

    @override
  Future<void> renameClass(String id, String name) =>
      _record('rename:$id:$name');

  @override
  Future<void> deleteClass(String id) => _record('delete:$id');

  @override
  Future<void> setTeacherAssigned(String classId, String uid, bool assigned) =>
      _record('teacher:$classId:$uid:$assigned');

  @override
  Future<void> setStudentAssigned(String classId, String uid, bool assigned) =>
      _record('student:$classId:$uid:$assigned');
}

class _FakeUsersRepository implements UsersAdminRepository {
  final controller = StreamController<List<AppUser>>.broadcast();

  @override
  Stream<List<AppUser>> watchUsers() => controller.stream;

  @override
  Future<void> setRole(String uid, UserRole role) async {}
    @override
  Future<void> setSuspended(String uid, bool suspended) async {}
}

Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  group('ClassesCubit', () {
    late _FakeClassesRepository repo;
    late ClassesCubit cubit;

    setUp(() {
      repo = _FakeClassesRepository();
      cubit = ClassesCubit(repo);
    });

    tearDown(() async {
      await cubit.close();
      await repo.controller.close();
    });

    test('loads classes from the repository', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();

      expect(cubit.state.status, ClassesStatus.loaded);
      expect(cubit.state.classes.single.name, '3/B');
    });

    test('createClass trims the name', () async {
      await cubit.createClass('  3/B  ');
      expect(repo.calls, ['create:3/B']);
    });

    test('createClass ignores an empty name', () async {
      await cubit.createClass('   ');
      expect(repo.calls, isEmpty);
    });

    test('createClass rejects a duplicate name (case-insensitive)', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();

      await cubit.createClass('3/b');

      expect(repo.calls, isEmpty);
      expect(
        cubit.state.errorMessage,
        'A class with this name already exists.',
      );
    });

    test('createClass failure sets an error message', () async {
      repo.shouldFail = true;
      await cubit.createClass('3/B');

      expect(
        cubit.state.errorMessage,
        'Could not add the class. Please try again.',
      );
    });

        test('renameClass trims the name and calls the repository', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();

      await cubit.renameClass('1', '  4/A  ');

      expect(repo.calls, ['rename:1:4/A']);
    });

    test('renameClass ignores an empty name', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();

      await cubit.renameClass('1', '   ');

      expect(repo.calls, isEmpty);
    });

    test('renameClass ignores an unchanged name', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();

      await cubit.renameClass('1', '3/B');

      expect(repo.calls, isEmpty);
    });

    test('renameClass rejects a name used by another class', () async {
      repo.controller.add([
        const SchoolClass(id: '1', name: '3/B'),
        const SchoolClass(id: '2', name: '4/A'),
      ]);
      await _pump();

      await cubit.renameClass('1', '4/a');

      expect(repo.calls, isEmpty);
      expect(
        cubit.state.errorMessage,
        'A class with this name already exists.',
      );
    });

    test('renameClass allows changing only the letter case', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/b')]);
      await _pump();

      await cubit.renameClass('1', '3/B');

      expect(repo.calls, ['rename:1:3/B']);
    });

    test('renameClass failure sets an error message', () async {
      repo.controller.add([const SchoolClass(id: '1', name: '3/B')]);
      await _pump();
      repo.shouldFail = true;

      await cubit.renameClass('1', '4/A');

      expect(
        cubit.state.errorMessage,
        'Could not rename the class. Please try again.',
      );
    });

    test('deleteClass calls the repository', () async {
      await cubit.deleteClass('1');
      expect(repo.calls, ['delete:1']);
    });
  });

  group('ClassDetailsCubit', () {
    late _FakeClassesRepository classes;
    late _FakeUsersRepository users;
    late ClassDetailsCubit cubit;

    setUp(() {
      classes = _FakeClassesRepository();
      users = _FakeUsersRepository();
      cubit = ClassDetailsCubit(classId: 'c1', classes: classes, users: users);
    });

    tearDown(() async {
      await cubit.close();
      await classes.controller.close();
      await users.controller.close();
    });

    test('splits users into teachers and students by role', () async {
      classes.controller.add([
        const SchoolClass(id: 'c1', name: '3/B', teacherIds: ['t1']),
      ]);
      users.controller.add([
        const AppUser(uid: 't1', role: UserRole.teacher),
        const AppUser(uid: 's1', role: UserRole.student),
        const AppUser(uid: 'p1'), // pending
      ]);
      await _pump();

      expect(cubit.state.status, ClassDetailsStatus.loaded);
      expect(cubit.state.schoolClass!.teacherIds, ['t1']);
      expect(cubit.state.teachers.single.uid, 't1');
      expect(cubit.state.students.single.uid, 's1');
    });

    test('reports notFound when the class does not exist', () async {
      classes.controller.add([const SchoolClass(id: 'other', name: 'X')]);
      users.controller.add(const []);
      await _pump();

      expect(cubit.state.status, ClassDetailsStatus.notFound);
    });

    test('setTeacher and setStudent call the repository', () async {
      await cubit.setTeacher('t1', true);
      await cubit.setStudent('s1', false);

      expect(classes.calls, ['teacher:c1:t1:true', 'student:c1:s1:false']);
    });

    test('update failure sets an error message', () async {
      classes.shouldFail = true;
      await cubit.setTeacher('t1', true);

      expect(
        cubit.state.errorMessage,
        'Could not update the class. Please try again.',
      );
    });
  });
}