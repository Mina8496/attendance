import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import 'load_status.dart';

class ClassStudentsState {
  const ClassStudentsState({
    this.loadStatus = LoadStatus.loading,
    this.schoolClass,
    this.students = const [],
    this.query = '',
    this.errorMessage,
  });

  final LoadStatus loadStatus;
  final SchoolClass? schoolClass;
  final List<AppUser> students; // كل المخدومين المسجّلين
  final String query;
  final String? errorMessage;

  /// المخدومين بعد البحث (بالاسم أو الإيميل أو التليفون)
  List<AppUser> get visibleStudents {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return students;
    return students
        .where(
          (s) => [s.displayName, s.email, s.phone].any(
            (v) => v != null && v.toLowerCase().contains(q),
          ),
        )
        .toList();
  }

  ClassStudentsState copyWith({
    LoadStatus? loadStatus,
    SchoolClass? schoolClass,
    List<AppUser>? students,
    String? query,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ClassStudentsState(
      loadStatus: loadStatus ?? this.loadStatus,
      schoolClass: schoolClass ?? this.schoolClass,
      students: students ?? this.students,
      query: query ?? this.query,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}