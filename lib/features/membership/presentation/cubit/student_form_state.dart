enum StudentFormStatus { idle, saving, saved }

class StudentFormState {
  const StudentFormState({
    this.status = StudentFormStatus.idle,
    this.errorMessage,
  });

  final StudentFormStatus status;
  final String? errorMessage;

  StudentFormState copyWith({
    StudentFormStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StudentFormState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}