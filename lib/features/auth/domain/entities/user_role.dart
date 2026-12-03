enum UserRole {
  admin,
  teacher,
  student,
  pending;

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.pending, // لو مفيش role يبقى مستني
    );
  }
}