import '../../../auth/data/datasources/users_remote_data_source.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../domain/repositories/users_admin_repository.dart';

class UsersAdminRepositoryImpl implements UsersAdminRepository {
  UsersAdminRepositoryImpl(this._users);

  final UsersRemoteDataSource _users;

  @override
  Stream<List<AppUser>> watchUsers() {
    return _users.watchAllUsers().map((list) => [...list]..sort(_compare));
  }

  @override
  Future<void> setRole(String uid, UserRole role) =>
      _users.updateRole(uid, role);

  @override
  Future<void> setSuspended(String uid, bool suspended) =>
      _users.setSuspended(uid, suspended);

  // الـ pending الأول، وبعدين أبجديًا بالاسم
  int _compare(AppUser a, AppUser b) {
    final aOrder = a.role == UserRole.pending ? 0 : 1;
    final bOrder = b.role == UserRole.pending ? 0 : 1;
    if (aOrder != bOrder) return aOrder.compareTo(bOrder);
    final aName = (a.displayName ?? a.email ?? '').toLowerCase();
    final bName = (b.displayName ?? b.email ?? '').toLowerCase();
    return aName.compareTo(bName);
  }
}
