import 'user_role.dart';

class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.role = UserRole.pending,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final UserRole role;

  AppUser copyWith({UserRole? role}) => AppUser(
        uid: uid,
        email: email,
        displayName: displayName,
        role: role ?? this.role,
      );
}