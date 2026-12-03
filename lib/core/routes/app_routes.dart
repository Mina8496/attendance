import 'package:attendance/features/auth/presentation/pages/auth_gate.dart';
import 'package:attendance/features/auth/presentation/pages/register_page.dart';
import 'package:attendance/features/splash/presentation/pages/splash_page.dart';
import 'package:go_router/go_router.dart';

abstract class AppRouter {
  static const kAuthGate = '/';
  static const kSplashPage = '/splashPage';
  static const kRegisterPage = '/registerPage';

  static final router = GoRouter(
    routes: [
      GoRoute(path: kAuthGate, builder: (context, state) => const AuthGate()),
      GoRoute(
        path: kSplashPage,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: kRegisterPage,
        builder: (context, state) => const RegisterPage(),
      ),
    ],
  );
}
