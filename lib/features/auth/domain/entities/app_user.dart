import 'user_role.dart';

class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.phone,
    this.role = UserRole.pending,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? phone;
  final UserRole role;

  /// الإيميل والتليفون في سطر واحد (للعرض في القوايم)
  String get contact => [
    email,
    phone,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' • ');

  AppUser copyWith({UserRole? role}) => AppUser(
    uid: uid,
    email: email,
    displayName: displayName,
    phone: phone,
    role: role ?? this.role,
  );
}