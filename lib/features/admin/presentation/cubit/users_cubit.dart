import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../domain/repositories/users_admin_repository.dart';
import 'users_state.dart';

class UsersCubit extends Cubit<UsersState> {
  UsersCubit(this._repository) : super(const UsersState()) {
    _subscription = _repository.watchUsers().listen(
      _onUsers,
      onError: (Object error, StackTrace stackTrace) {
        developer.log('Users error', error: error, stackTrace: stackTrace);
        emit(
          state.copyWith(
            status: UsersStatus.failure,
            errorMessage: 'Could not load users. Please try again.',
          ),
        );
      },
    );
  }

  final UsersAdminRepository _repository;
  late final StreamSubscription<List<AppUser>> _subscription;

  void _onUsers(List<AppUser> users) {
    emit(
      state.copyWith(
        status: UsersStatus.loaded,
                users: users.where((user) => user.hasAccount).toList(),
        clearError: true,
      ),
    );
  }

  Future<void> changeRole(String uid, UserRole role) async {
    emit(state.copyWith(clearError: true));
    try {
      await _repository.setRole(uid, role);
      // مش محتاجين نعمل emit: الـ stream هيبعت القايمة المحدّثة لوحده
    } catch (error, stackTrace) {
      developer.log('Change role error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not change role. Please try again.',
        ),
      );
    }
  }

    Future<void> setSuspended(String uid, bool suspended) async {
    emit(state.copyWith(clearError: true));

    // المدير ما يتوقفش (والقواعد بتمنعه كمان)
    final isAdmin = state.users.any(
      (u) => u.uid == uid && u.role == UserRole.admin,
    );
    if (suspended && isAdmin) {
      emit(state.copyWith(errorMessage: 'Admin accounts cannot be suspended.'));
      return;
    }

    try {
      await _repository.setSuspended(uid, suspended);
      // الـ stream هيبعت القايمة المحدّثة لوحده
    } catch (error, stackTrace) {
      developer.log(
        'Set suspended error',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          errorMessage: suspended
              ? 'Could not suspend the account. Please try again.'
              : 'Could not reactivate the account. Please try again.',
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