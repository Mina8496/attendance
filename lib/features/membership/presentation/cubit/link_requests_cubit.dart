import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/link_request.dart';
import '../../domain/repositories/student_records_repository.dart';
import 'link_requests_state.dart';
import 'load_status.dart';

/// طلبات الربط في فصل: الخادم يطلب ويلغي، والمدير يوافق (دمج) أو يرفض.
class LinkRequestsCubit extends Cubit<LinkRequestsState> {
  LinkRequestsCubit({
    required this.classId,
    required StudentRecordsRepository repository,
  }) : _repository = repository,
       super(const LinkRequestsState()) {
    _subscription = repository
        .watchLinkRequests(classId)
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
              'Link requests error',
              error: error,
              stackTrace: stackTrace,
            );
            emit(
              state.copyWith(
                loadStatus: LoadStatus.failure,
                errorMessage: 'Could not load link requests. Please try again.',
              ),
            );
          },
        );
  }

  final String classId;
  final StudentRecordsRepository _repository;
  late final StreamSubscription<List<LinkRequest>> _subscription;

  /// الخادم يطلب ربط السجل [record] بالحساب [account]
  Future<void> requestLink({
    required AppUser record,
    required AppUser account,
  }) => _run(
    () => _repository.requestLink(
      classId: classId,
      record: record,
      account: account,
    ),
    'Could not send the link request. Please try again.',
  );

  /// المدير يوافق: الدمج بيتنفذ
  Future<void> approve(LinkRequest request) => _run(
    () => _repository.approveLinkRequest(request),
    'Could not link the account. Please try again.',
  );

  /// المدير يرفض، أو الخادم يلغي طلبه
  Future<void> reject(LinkRequest request) => _run(
    () => _repository.rejectLinkRequest(request),
    'Could not update the request. Please try again.',
  );

  Future<void> _run(
    Future<void> Function() action,
    String errorMessage,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true));
    try {
      await action();
      if (isClosed) return;
      emit(state.copyWith(busy: false));
    } catch (error, stackTrace) {
      developer.log('Link request error', error: error, stackTrace: stackTrace);
      if (isClosed) return;
      emit(state.copyWith(busy: false, errorMessage: errorMessage));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}