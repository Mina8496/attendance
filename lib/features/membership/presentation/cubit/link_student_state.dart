import '../../../auth/domain/entities/app_user.dart';
import 'load_status.dart';

class LinkStudentState {
  const LinkStudentState({
    this.loadStatus = LoadStatus.loading,
    this.candidates = const [],
    this.query = '',
    this.linking = false,
    this.linked = false,
    this.errorMessage,
  });

  final LoadStatus loadStatus;
  final List<AppUser> candidates; // الحسابات الحقيقية (اللي فيها نفس التليفون فوق)
  final String query;
  final bool linking;
  final bool linked;
  final String? errorMessage;

  List<AppUser> get visibleCandidates {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return candidates;
    return candidates
        .where(
          (a) => [a.displayName, a.email, a.phone].any(
            (v) => v != null && v.toLowerCase().contains(q),
          ),
        )
        .toList();
  }

  LinkStudentState copyWith({
    LoadStatus? loadStatus,
    List<AppUser>? candidates,
    String? query,
    bool? linking,
    bool? linked,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LinkStudentState(
      loadStatus: loadStatus ?? this.loadStatus,
      candidates: candidates ?? this.candidates,
      query: query ?? this.query,
      linking: linking ?? this.linking,
      linked: linked ?? this.linked,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}