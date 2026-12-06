import '../../domain/entities/link_request.dart';
import 'load_status.dart';

class LinkRequestsState {
  const LinkRequestsState({
    this.loadStatus = LoadStatus.loading,
    this.requests = const [],
    this.busy = false,
    this.errorMessage,
  });

  final LoadStatus loadStatus;
  final List<LinkRequest> requests;

  /// true وإحنا بننفّذ عملية (الدمج ممكن ياخد ثواني)
  final bool busy;
  final String? errorMessage;

  /// طلب الربط الخاص بالمخدوم ده (لو موجود)
  LinkRequest? requestFor(String recordId) {
    for (final request in requests) {
      if (request.recordId == recordId) return request;
    }
    return null;
  }

  LinkRequestsState copyWith({
    LoadStatus? loadStatus,
    List<LinkRequest>? requests,
    bool? busy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LinkRequestsState(
      loadStatus: loadStatus ?? this.loadStatus,
      requests: requests ?? this.requests,
      busy: busy ?? this.busy,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}