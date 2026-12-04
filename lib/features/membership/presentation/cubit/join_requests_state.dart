import '../../domain/entities/join_request.dart';
import 'load_status.dart';

class JoinRequestsState {
  const JoinRequestsState({
    this.loadStatus = LoadStatus.loading,
    this.requests = const [],
    this.errorMessage,
  });

  final LoadStatus loadStatus;
  final List<JoinRequest> requests;
  final String? errorMessage;

  JoinRequestsState copyWith({
    LoadStatus? loadStatus,
    List<JoinRequest>? requests,
    String? errorMessage,
    bool clearError = false,
  }) {
    return JoinRequestsState(
      loadStatus: loadStatus ?? this.loadStatus,
      requests: requests ?? this.requests,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}