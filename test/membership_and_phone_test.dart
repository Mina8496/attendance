import 'dart:async';

import 'package:attendance/core/utils/phone.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/classes/domain/entities/school_class.dart';
import 'package:attendance/features/membership/domain/entities/join_request.dart';
import 'package:attendance/features/membership/domain/repositories/membership_repository.dart';
import 'package:attendance/features/membership/presentation/cubit/class_students_cubit.dart';
import 'package:attendance/features/membership/presentation/cubit/join_requests_cubit.dart';
import 'package:attendance/features/membership/presentation/cubit/load_status.dart';
import 'package:attendance/features/membership/presentation/cubit/student_classes_cubit.dart';
import 'package:attendance/features/membership/presentation/cubit/student_classes_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMembershipRepository implements MembershipRepository {
  final classController = StreamController<SchoolClass?>.broadcast();
  final studentsController = StreamController<List<AppUser>>.broadcast();
  final requestsController = StreamController<List<JoinRequest>>.broadcast();
  final allClassesController = StreamController<List<SchoolClass>>.broadcast();
  final myRequestsController = StreamController<Set<String>>.broadcast();
  final calls = <String>[];
  bool shouldFail = false;

  Future<void> _record(String call) async {
    if (shouldFail) throw Exception('boom');
    calls.add(call);
  }

  @override
  Stream<SchoolClass?> watchClass(String classId) => classController.stream;

  @override
  Stream<List<AppUser>> watchStudents() => studentsController.stream;

  @override
  Future<void> setStudentAssigned(String classId, String uid, bool assigned) =>
      _record('assign:$classId:$uid:$assigned');

  @override
  Stream<List<JoinRequest>> watchClassRequests(String classId) =>
      requestsController.stream;

  @override
  Future<void> approveRequest(JoinRequest request) =>
      _record('approve:${request.classId}:${request.studentId}');

  @override
  Future<void> approveRequestAsTeacher(JoinRequest request) =>
      _record('approveTeacher:${request.classId}:${request.studentId}');

  @override
  Future<void> removeRequest(String classId, String studentId) =>
      _record('remove:$classId:$studentId');

  @override
  Stream<List<SchoolClass>> watchAllClasses() => allClassesController.stream;

  @override
  Stream<Set<String>> watchMyRequestedClassIds(String studentId) =>
      myRequestsController.stream;

  @override
  Future<void> requestToJoin({
    required SchoolClass schoolClass,
    required AppUser student,
  }) => _record('request:${schoolClass.id}:${student.uid}');
}

Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  test('normalizePhone removes spaces and dashes', () {
    expect(normalizePhone('0100 123-4567'), '01001234567');
  });

  test('isValidPhone accepts digits (and +) and rejects junk', () {
    expect(isValidPhone('01001234567'), true);
    expect(isValidPhone('+20 100 123 4567'), true);
    expect(isValidPhone('123'), false);
    expect(isValidPhone('abc12345678'), false);
  });

  group('ClassStudentsCubit', () {
    late _FakeMembershipRepository repo;
    late ClassStudentsCubit cubit;

    setUp(() {
      repo = _FakeMembershipRepository();
      cubit = ClassStudentsCubit(classId: 'c1', repository: repo);
    });

    tearDown(() async {
      await cubit.close();
      await repo.classController.close();
      await repo.studentsController.close();
    });

    Future<void> load() async {
      repo.classController.add(
        const SchoolClass(id: 'c1', name: '3/B', studentIds: ['s1']),
      );
      repo.studentsController.add(const [
        AppUser(
          uid: 's1',
          displayName: 'Mina',
          email: 'mina@x.com',
          phone: '0100',
          role: UserRole.student,
        ),
        AppUser(
          uid: 's2',
          displayName: 'Mariam',
          email: 'mariam@x.com',
          phone: '0111',
          role: UserRole.student,
        ),
      ]);
      await _pump();
    }

    test('loads the class and all students', () async {
      await load();

      expect(cubit.state.loadStatus, LoadStatus.ready);
      expect(cubit.state.students.length, 2);
      expect(cubit.state.schoolClass!.studentIds, ['s1']);
    });

    test('search matches name and phone', () async {
      await load();

      cubit.setQuery('mari');
      expect(cubit.state.visibleStudents.single.uid, 's2');

      cubit.setQuery('0100');
      expect(cubit.state.visibleStudents.single.uid, 's1');

      cubit.setQuery('');
      expect(cubit.state.visibleStudents.length, 2);
    });

    test('setStudent calls the repository', () async {
      await cubit.setStudent('s2', true);
      expect(repo.calls, ['assign:c1:s2:true']);
    });

    test('setStudent failure sets an error message', () async {
      repo.shouldFail = true;
      await cubit.setStudent('s2', true);

      expect(
        cubit.state.errorMessage,
        'Could not update the class. Please try again.',
      );
    });
  });

  group('JoinRequestsCubit', () {
    late _FakeMembershipRepository repo;
    late JoinRequestsCubit cubit;

    const request = JoinRequest(
      classId: 'c1',
      className: '3/B',
      studentId: 's1',
      studentName: 'Mina',
      studentPhone: '0100',
    );

    setUp(() {
      repo = _FakeMembershipRepository();
      cubit = JoinRequestsCubit(classId: 'c1', repository: repo);
    });

    tearDown(() async {
      await cubit.close();
      await repo.requestsController.close();
    });

    test('loads the requests of the class', () async {
      repo.requestsController.add([request]);
      await _pump();

      expect(cubit.state.loadStatus, LoadStatus.ready);
      expect(cubit.state.requests.single.studentName, 'Mina');
    });

    test('approve calls approveRequest', () async {
      await cubit.approve(request);
      expect(repo.calls, ['approve:c1:s1']);
    });
    test('approveAsTeacher calls approveRequestAsTeacher', () async {
      await cubit.approveAsTeacher(request);
      expect(repo.calls, ['approveTeacher:c1:s1']);
    });
    test('reject removes the request', () async {
      await cubit.reject(request);
      expect(repo.calls, ['remove:c1:s1']);
    });
  });

  group('StudentClassesCubit', () {
    late _FakeMembershipRepository repo;
    late StudentClassesCubit cubit;

    const c1 = SchoolClass(id: 'c1', name: 'A', studentIds: ['me']);
    const c2 = SchoolClass(id: 'c2', name: 'B');
    const c3 = SchoolClass(id: 'c3', name: 'C');

    setUp(() {
      repo = _FakeMembershipRepository();
      cubit = StudentClassesCubit(
        student: const AppUser(uid: 'me', role: UserRole.student),
        repository: repo,
      );
    });

    tearDown(() async {
      await cubit.close();
      await repo.allClassesController.close();
      await repo.myRequestsController.close();
    });

    test('marks each class as member, requested or none', () async {
      repo.allClassesController.add([c1, c2, c3]);
      repo.myRequestsController.add({'c2'});
      await _pump();

      expect(cubit.state.items.map((i) => i.membership), [
        ClassMembership.member,
        ClassMembership.requested,
        ClassMembership.none,
      ]);
    });

    test('requestToJoin and cancelRequest call the repository', () async {
      await cubit.requestToJoin(c3);
      await cubit.cancelRequest('c2');

      expect(repo.calls, ['request:c3:me', 'remove:c2:me']);
    });

    test('request failure sets an error message', () async {
      repo.shouldFail = true;
      await cubit.requestToJoin(c3);

      expect(
        cubit.state.errorMessage,
        'Could not send the request. Please try again.',
      );
    });
        test('pending limit: allows up to the max, then blocks', () async {
      final limited = StudentClassesCubit(
        student: const AppUser(uid: 'me'),
        repository: repo,
        maxRequests: 2,
      );
      addTearDown(limited.close);

      const a = SchoolClass(id: 'a', name: 'A');
      const b = SchoolClass(id: 'b', name: 'B');
      const c = SchoolClass(id: 'c', name: 'C');
      repo.allClassesController.add([a, b, c]);

      repo.myRequestsController.add({'a'});
      await _pump();
      await limited.requestToJoin(c);
      expect(repo.calls, ['request:c:me']);

      repo.myRequestsController.add({'a', 'b'});
      await _pump();
      await limited.requestToJoin(c);

      expect(repo.calls, ['request:c:me']); // مفيش طلب جديد
      expect(
        limited.state.errorMessage,
        'You can request up to 2 classes while waiting for approval.',
      );
    });
  });


}
