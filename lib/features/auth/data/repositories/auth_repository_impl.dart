import 'package:rxdart/rxdart.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/users_remote_data_source.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../auth_error_mapper.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._users);

  final AuthRemoteDataSource _remote;
  final UsersRemoteDataSource _users;

  AppUser _map(dynamic user) => AppUser(
    uid: user.uid as String,
    email: user.email as String?,
    displayName: user.displayName as String?,
  );

  @override
  Stream<AppUser?> authStateChanges() {
    return _remote.authStateChanges().switchMap((user) {
      if (user == null) return Stream<AppUser?>.value(null);

      return _users
          .watchProfile(user.uid)
          .map<AppUser?>(
            (profile) => AppUser(
              uid: user.uid,
              email: user.email,
              displayName: profile.displayName ?? user.displayName,
              role: profile.role,
            ),
          );
    });
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _guard(() async {
    final user = await _remote.signUp(email, password);
    await _users.createProfile(
      uid: user.uid,
      email: email.trim(),
      displayName: displayName.trim(),
    );
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: displayName.trim(),
    );
  });

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async => _map(await _remote.signIn(email, password)));

  @override
  Future<void> signOut() => _remote.signOut();

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw mapAuthException(e);
    }
  }
}
