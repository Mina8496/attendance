enum UserRole {
  admin,
  teacher,
  student,
  pending;

    /// الاسم اللي بيظهر للمستخدم. القيمة المتخزنة في Firestore (name) ما بتتغيرش.
  String get label => switch (this) {
    UserRole.admin => 'Admin',
    UserRole.teacher => 'خادم',
    UserRole.student => 'مخدوم',
    UserRole.pending => 'Pending',
  };

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.pending, // لو مفيش role يبقى مستني
    );
  }
}