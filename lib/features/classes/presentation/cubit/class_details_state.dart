import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/school_class.dart';

enum ClassDetailsStatus { loading, loaded, notFound, failure }

class ClassDetailsState {
  const ClassDetailsState({
    this.status = ClassDetailsStatus.loading,
    this.schoolClass,
    this.teachers = const [],
    this.students = const [],
    this.errorMessage,
  });

  final ClassDetailsStatus status;
  final SchoolClass? schoolClass;
  final List<AppUser> teachers; // كل المستخدمين اللي دورهم خادم
  final List<AppUser> students; // كل المستخدمين اللي دورهم مخدوم
  final String? errorMessage;

  ClassDetailsState copyWith({
    ClassDetailsStatus? status,
    SchoolClass? schoolClass,
    List<AppUser>? teachers,
    List<AppUser>? students,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ClassDetailsState(
      status: status ?? this.status,
      schoolClass: schoolClass ?? this.schoolClass,
      teachers: teachers ?? this.teachers,
      students: students ?? this.students,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}