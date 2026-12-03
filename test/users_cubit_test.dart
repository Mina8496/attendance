import 'dart:async';

import 'package:attendance/features/admin/domain/repositories/users_admin_repository.dart';
import 'package:attendance/features/admin/presentation/cubit/users_cubit.dart';
import 'package:attendance/features/admin/presentation/cubit/users_state.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeUsersAdminRepository implements UsersAdminRepository {
  final controller = StreamController<List<AppUser>>();
  String? lastUid;
  UserRole? lastRole;
  bool shouldFail = false;

  @override
  Stream<List<AppUser>> watchUsers() => controller.stream;

  @override
  Future<void> setRole(String uid, UserRole role) async {
    if (shouldFail) throw Exception('boom');
    lastUid = uid;
    lastRole = role;
  }
}

void main() {
  late FakeUsersAdminRepository repo;
  late UsersCubit cubit;

  setUp(() {
    repo = FakeUsersAdminRepository();
    cubit = UsersCubit(repo);
  });

  tearDown(() async {
    await cubit.close();
    await repo.controller.close();
  });

  test('starts in loading state', () {
    expect(cubit.state.status, UsersStatus.loading);
  });

  test('emits loaded with the users from the repository', () async {
    repo.controller.add([
      const AppUser(uid: '1', email: 'a@a.com', displayName: 'A'),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, UsersStatus.loaded);
    expect(cubit.state.users.single.uid, '1');
  });

  test('emits failure when the stream errors', () async {
    repo.controller.addError(Exception('x'));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, UsersStatus.failure);
    expect(cubit.state.errorMessage, isNotNull);
  });

  test('changeRole sends uid and role to the repository', () async {
    await cubit.changeRole('1', UserRole.teacher);

    expect(repo.lastUid, '1');
    expect(repo.lastRole, UserRole.teacher);
    expect(cubit.state.errorMessage, isNull);
  });

  test('changeRole failure sets an error message', () async {
    repo.shouldFail = true;
    await cubit.changeRole('1', UserRole.teacher);

    expect(cubit.state.errorMessage, 'Could not change role. Please try again.');
  });
}