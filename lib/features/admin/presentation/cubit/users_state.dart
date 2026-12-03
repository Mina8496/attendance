import '../../../auth/domain/entities/app_user.dart';

enum UsersStatus { loading, loaded, failure }

class UsersState {
  const UsersState({
    this.status = UsersStatus.loading,
    this.users = const [],
    this.errorMessage,
  });

  final UsersStatus status;
  final List<AppUser> users;
  final String? errorMessage;

  UsersState copyWith({
    UsersStatus? status,
    List<AppUser>? users,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UsersState(
      status: status ?? this.status,
      users: users ?? this.users,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}