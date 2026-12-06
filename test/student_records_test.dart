import 'dart:async';

import 'package:attendance/features/membership/domain/entities/link_request.dart';
import 'package:attendance/features/membership/presentation/cubit/link_requests_cubit.dart';import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/membership/domain/repositories/student_records_repository.dart';
import 'package:attendance/features/membership/presentation/cubit/link_student_cubit.dart';
import 'package:attendance/features/membership/presentation/cubit/load_status.dart';
import 'package:attendance/features/membership/presentation/cubit/student_form_cubit.dart';
import 'package:attendance/features/membership/presentation/cubit/student_form_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements StudentRecordsRepository {
  Object? error;
  List<AppUser> candidates = const [];
  final added = <({String name, String? phone, String? classId})>[];
  final updated = <({String id, String name, String? phone})>[];
  final linked = <({String recordId, String accountUid})>[];
    final linkRequestsController = StreamController<List<LinkRequest>>.broadcast();
  final requestedLinks = <({String classId, String recordId, String accountUid})>[];
  final approvedLinks = <String>[];
  final rejectedLinks = <String>[];

  @override
  Stream<List<LinkRequest>> watchLinkRequests(String classId) =>
      linkRequestsController.stream;

  @override
  Future<void> requestLink({
    required String classId,
    required AppUser record,
    required AppUser account,
  }) async {
    if (error != null) throw error!;
    requestedLinks.add(
      (classId: classId, recordId: record.uid, accountUid: account.uid),
    );
  }

  @override
  Future<void> approveLinkRequest(LinkRequest request) async {
    if (error != null) throw error!;
    approvedLinks.add(request.recordId);
  }

  @override
  Future<void> rejectLinkRequest(LinkRequest request) async {
    if (error != null) throw error!;
    rejectedLinks.add(request.recordId);
  }

  @override
  Future<void> addStudent({
    required String name,
    String? phone,
    String? classId,
  }) async {
    if (error != null) throw error!;
    added.add((name: name, phone: phone, classId: classId));
  }

    @override
  Future<AppUser?> getUser(String id) async => null;

  @override
  Future<void> updateStudent({
    required String id,
    required String name,
    String? phone,
  }) async {
    if (error != null) throw error!;
    updated.add((id: id, name: name, phone: phone));
  }

  @override
  Future<List<AppUser>> getLinkCandidates() async {
    if (error != null) throw error!;
    return candidates;
  }

  @override
  Future<void> linkToAccount({
    required String recordId,
    required String accountUid,
  }) async {
    if (error != null) throw error!;
    linked.add((recordId: recordId, accountUid: accountUid));
  }
}

void main() {
  group('StudentFormCubit', () {
    test('empty name shows an error and saves nothing', () async {
      final repo = _FakeRepo();
      final cubit = StudentFormCubit(repository: repo, classId: 'c1');
      addTearDown(cubit.close);

      await cubit.submit(name: '   ', phone: '');

      expect(cubit.state.errorMessage, isNotNull);
      expect(repo.added, isEmpty);
    });

    test('adds a student with phone and class', () async {
      final repo = _FakeRepo();
      final cubit = StudentFormCubit(repository: repo, classId: 'c1');
      addTearDown(cubit.close);

      await cubit.submit(name: ' Mina ', phone: '01012345678');

      expect(repo.added, hasLength(1));
      expect(repo.added.first.name, 'Mina');
      expect(repo.added.first.phone, '01012345678');
      expect(repo.added.first.classId, 'c1');
      expect(cubit.state.status, StudentFormStatus.saved);
    });

    test('blank phone is saved as null', () async {
      final repo = _FakeRepo();
      final cubit = StudentFormCubit(repository: repo, classId: 'c1');
      addTearDown(cubit.close);

      await cubit.submit(name: 'Mina', phone: '  ');

      expect(repo.added.first.phone, isNull);
    });

    test('invalid phone shows an error and saves nothing', () async {
      final repo = _FakeRepo();
      final cubit = StudentFormCubit(repository: repo, classId: 'c1');
      addTearDown(cubit.close);

      await cubit.submit(name: 'Mina', phone: '123');

      expect(cubit.state.errorMessage, isNotNull);
      expect(repo.added, isEmpty);
    });

    test('repository failure shows an error and stays open', () async {
      final repo = _FakeRepo()..error = Exception('boom');
      final cubit = StudentFormCubit(repository: repo, classId: 'c1');
      addTearDown(cubit.close);

      await cubit.submit(name: 'Mina', phone: '');

      expect(cubit.state.status, StudentFormStatus.idle);
      expect(cubit.state.errorMessage, isNotNull);
    });

    test('editing updates the existing record', () async {
      final repo = _FakeRepo();
      final cubit = StudentFormCubit(
        repository: repo,
        editing: const AppUser(uid: 'u1', displayName: 'Old', hasAccount: false),
      );
      addTearDown(cubit.close);

      await cubit.submit(name: 'New', phone: '');

      expect(repo.updated, hasLength(1));
      expect(repo.updated.first.id, 'u1');
      expect(repo.updated.first.name, 'New');
      expect(repo.added, isEmpty);
      expect(cubit.state.status, StudentFormStatus.saved);
    });
  });

  group('LinkStudentCubit', () {
    const record = AppUser(
      uid: 'rec1',
      displayName: 'Mina',
      phone: '01011112222',
      hasAccount: false,
    );

    _FakeRepo repoWithAccounts() => _FakeRepo()
      ..candidates = const [
        AppUser(uid: 'a', displayName: 'Ali', phone: '01099999999'),
        AppUser(uid: 'b', displayName: 'Zed', phone: '01011112222'),
      ];

    test('loads accounts and puts the same phone first', () async {
      final cubit = LinkStudentCubit(
        repository: repoWithAccounts(),
        record: record,
      );
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.loadStatus, LoadStatus.ready);
      expect(cubit.state.candidates.first.uid, 'b');
    });

    test('search filters the accounts', () async {
      final cubit = LinkStudentCubit(
        repository: repoWithAccounts(),
        record: record,
      );
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      cubit.setQuery('ali');

      expect(cubit.state.visibleCandidates, hasLength(1));
      expect(cubit.state.visibleCandidates.first.uid, 'a');
    });

    test('link success marks linked', () async {
      final repo = repoWithAccounts();
      final cubit = LinkStudentCubit(repository: repo, record: record);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      await cubit.link(cubit.state.candidates.first);

      expect(repo.linked, hasLength(1));
      expect(repo.linked.first.recordId, 'rec1');
      expect(repo.linked.first.accountUid, 'b');
      expect(cubit.state.linked, isTrue);
    });

    test('link failure shows an error', () async {
      final repo = repoWithAccounts();
      final cubit = LinkStudentCubit(repository: repo, record: record);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      repo.error = Exception('boom');
      await cubit.link(cubit.state.candidates.first);

      expect(cubit.state.linked, isFalse);
      expect(cubit.state.linking, isFalse);
      expect(cubit.state.errorMessage, isNotNull);
    });
  });
    group('LinkRequestsCubit', () {
    const request = LinkRequest(
      classId: 'c1',
      recordId: 'rec1',
      recordName: 'Mina',
      accountUid: 'acc1',
      accountName: 'Mina Account',
    );
    const record = AppUser(uid: 'rec1', displayName: 'Mina', hasAccount: false);
    const account = AppUser(uid: 'acc1', displayName: 'Mina Account');

    late _FakeRepo repo;
    late LinkRequestsCubit cubit;

    setUp(() {
      repo = _FakeRepo();
      cubit = LinkRequestsCubit(classId: 'c1', repository: repo);
    });

    tearDown(() async {
      await cubit.close();
      await repo.linkRequestsController.close();
    });

    test('loads the link requests of the class', () async {
      repo.linkRequestsController.add([request]);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.loadStatus, LoadStatus.ready);
      expect(cubit.state.requestFor('rec1')?.accountUid, 'acc1');
      expect(cubit.state.requestFor('other'), isNull);
    });

    test('requestLink calls the repository', () async {
      await cubit.requestLink(record: record, account: account);

      expect(repo.requestedLinks, hasLength(1));
      expect(repo.requestedLinks.first.classId, 'c1');
      expect(repo.requestedLinks.first.recordId, 'rec1');
      expect(repo.requestedLinks.first.accountUid, 'acc1');
      expect(cubit.state.busy, isFalse);
    });

    test('approve calls the repository', () async {
      await cubit.approve(request);
      expect(repo.approvedLinks, ['rec1']);
    });

    test('reject calls the repository', () async {
      await cubit.reject(request);
      expect(repo.rejectedLinks, ['rec1']);
    });

    test('failure sets an error and stops being busy', () async {
      repo.error = Exception('boom');
      await cubit.approve(request);

      expect(cubit.state.busy, isFalse);
      expect(cubit.state.errorMessage, isNotNull);
    });
  });
}