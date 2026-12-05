import '../../../classes/domain/entities/school_class.dart';
import 'load_status.dart';

enum ClassMembership { member, requested, none }

class StudentClassItem {
  const StudentClassItem({required this.schoolClass, required this.membership});

  final SchoolClass schoolClass;
  final ClassMembership membership;
}

class StudentClassesState {
  const StudentClassesState({
    this.loadStatus = LoadStatus.loading,
    this.items = const [],
    this.errorMessage,
  });

  final LoadStatus loadStatus;
  final List<StudentClassItem> items;
  final String? errorMessage;
    /// عدد الفصول اللي المستخدم طالب الانضمام ليها ولسه مستني
  int get requestedCount =>
      items.where((i) => i.membership == ClassMembership.requested).length;

  StudentClassesState copyWith({
    LoadStatus? loadStatus,
    List<StudentClassItem>? items,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StudentClassesState(
      loadStatus: loadStatus ?? this.loadStatus,
      items: items ?? this.items,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}