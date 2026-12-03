import '../../domain/entities/school_class.dart';

enum ClassesStatus { loading, loaded, failure }

class ClassesState {
  const ClassesState({
    this.status = ClassesStatus.loading,
    this.classes = const [],
    this.errorMessage,
  });

  final ClassesStatus status;
  final List<SchoolClass> classes;
  final String? errorMessage;

  ClassesState copyWith({
    ClassesStatus? status,
    List<SchoolClass>? classes,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ClassesState(
      status: status ?? this.status,
      classes: classes ?? this.classes,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}