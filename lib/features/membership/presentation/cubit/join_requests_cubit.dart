import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/join_request.dart';
import '../../domain/repositories/membership_repository.dart';
import 'join_requests_state.dart';
import 'load_status.dart';

class JoinRequestsCubit extends Cubit<JoinRequestsState> {
  JoinRequestsCubit({
    required String classId,
    required MembershipRepository repository,
  }) : _repository = repository,
       super(const JoinRequestsState()) {
    _subscription = repository
        .watchClassRequests(classId)
        .listen(
          (requests) => emit(
            state.copyWith(
              loadStatus: LoadStatus.ready,
              requests: requests,
              clearError: true,
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            developer.log(
              'Join requests error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                loadStatus: LoadStatus.failure,
                errorMessage: 'Could not load requests. Please try again.',
              ),
            );
          },
        );
  }

  final MembershipRepository _repository;
  late final StreamSubscription<List<JoinRequest>> _subscription;

  Future<void> approve(JoinRequest request) =>
      _run(() => _repository.approveRequest(request));

  Future<void> approveAsTeacher(JoinRequest request) =>
      _run(() => _repository.approveRequestAsTeacher(request));

  Future<void> reject(JoinRequest request) =>
      _run(() => _repository.removeRequest(request.classId, request.studentId));

  Future<void> _run(Future<void> Function() action) async {
    emit(state.copyWith(clearError: true));
    try {
      await action();
    } catch (error, stackTrace) {
      developer.log(
        'Request action error',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          errorMessage: 'Could not update the request. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
