import 'user_role.dart';

class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.phone,
    this.role = UserRole.pending,
    this.hasAccount = true,
    this.suspended = false,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? phone;
  final UserRole role;

  /// false = مخدوم أضافه الخادم/المدير ولسه ملوش حساب
  final bool hasAccount;

  /// true = المدير أوقف الحساب (الدور والفصول بتفضل زي ما هي)
  final bool suspended;

  /// الإيميل والتليفون في سطر واحد (للعرض في القوايم)
  String get contact => [
    if (!hasAccount) 'No account',
    email,
    phone,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' • ');

  AppUser copyWith({UserRole? role, bool? suspended}) => AppUser(
    uid: uid,
    email: email,
    displayName: displayName,
    phone: phone,
    role: role ?? this.role,
    hasAccount: hasAccount,
    suspended: suspended ?? this.suspended,
  );
}