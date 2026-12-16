import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';

abstract class UsersAdminRepository {
  Stream<List<AppUser>> watchUsers();
  Future<void> setRole(String uid, UserRole role);
  Future<void> setSuspended(String uid, bool suspended);
}