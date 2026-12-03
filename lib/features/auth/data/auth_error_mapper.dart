import 'package:firebase_auth/firebase_auth.dart';

import '../domain/failures/auth_failure.dart';

AuthFailure mapAuthException(FirebaseAuthException e) {
  switch (e.code) {
    // الثلاثة دول رسالتهم واحدة قصدًا: منقولش هل الإيميل موجود ولا لأ (أمان)
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
      return const AuthFailure('Incorrect email or password.');
    case 'invalid-email':
      return const AuthFailure('Please enter a valid email address.');
    case 'user-disabled':
      return const AuthFailure('This account has been disabled.');
    case 'too-many-requests':
      return const AuthFailure('Too many attempts. Please try again later.');
    case 'network-request-failed':
      return const AuthFailure(
        'No internet connection. Please check your network.',
      );
    case 'email-already-in-use':
      return const AuthFailure('This email is already registered.');
    case 'weak-password':
      return const AuthFailure(
        'Password is too weak. Use at least 6 characters.',
      );
    default:
      return const AuthFailure('Something went wrong. Please try again.');
  }
}
