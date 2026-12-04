import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/repositories/student_records_repository.dart';
import 'link_student_state.dart';
import 'load_status.dart';

/// بيخدم نافذة ربط مخدوم من غير حساب بحساب حقيقي (للمدير).
class LinkStudentCubit extends Cubit<LinkStudentState> {
  LinkStudentCubit({
    required this._repository,
    required this.record,
  }) : super(const LinkStudentState()) {
    _load();
  }

  /// المخدوم اللي من غير حساب
  final AppUser record;
  final StudentRecordsRepository _repository;

  Future<void> _load() async {
    try {
      final accounts = await _repository.getLinkCandidates();
      if (isClosed) return;
      emit(
        state.copyWith(
          loadStatus: LoadStatus.ready,
          candidates: _sorted(accounts),
        ),
      );
    } catch (error, stackTrace) {
      developer.log('Load accounts error', error: error, stackTrace: stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          loadStatus: LoadStatus.failure,
          errorMessage: 'Could not load accounts. Please try again.',
        ),
      );
    }
  }

  /// اللي ليهم نفس التليفون فوق، وبعدين بالاسم.
  List<AppUser> _sorted(List<AppUser> accounts) {
    final phone = record.phone;
    bool matches(AppUser a) =>
        phone != null && phone.isNotEmpty && a.phone == phone;
    String nameOf(AppUser a) => (a.displayName ?? a.email ?? '').toLowerCase();

    final list = [...accounts];
    list.sort((a, b) {
      final byPhone = (matches(b) ? 1 : 0) - (matches(a) ? 1 : 0);
      if (byPhone != 0) return byPhone;
      return nameOf(a).compareTo(nameOf(b));
    });
    return list;
  }

  void setQuery(String query) => emit(state.copyWith(query: query));

  Future<void> link(AppUser account) async {
    if (state.linking) return;
    emit(state.copyWith(linking: true, clearError: true));
    try {
      await _repository.linkToAccount(
        recordId: record.uid,
        accountUid: account.uid,
      );
      if (isClosed) return;
      emit(state.copyWith(linking: false, linked: true));
    } catch (error, stackTrace) {
      developer.log('Link student error', error: error, stackTrace: stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          linking: false,
          errorMessage: 'Could not link the account. Please try again.',
        ),
      );
    }
  }
}