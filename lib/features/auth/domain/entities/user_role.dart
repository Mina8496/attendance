import 'package:attendance/core/l10n/app_language.dart';

enum UserRole {
  admin,
  teacher,
  student,
  pending;

    /// الاسم اللي بيظهر للمستخدم. القيمة المتخزنة في Firestore (name) ما بتتغيرش.
  String get label {
    final arabic = AppLanguage.instance.locale.value.languageCode == 'ar';
    return switch (this) {
      UserRole.admin => arabic ? 'مدير' : 'Admin',
      UserRole.teacher => arabic ? 'خادم' : 'Teacher',
      UserRole.student => arabic ? 'مخدوم' : 'Student',
      UserRole.pending => arabic ? 'قيد المراجعة' : 'Pending',
    };
  }

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.pending, // لو مفيش role يبقى مستني
    );
  }
}
