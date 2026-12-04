import 'package:attendance/features/admin/presentation/pages/admin_home_page.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:attendance/features/auth/presentation/pages/pending_approval_page.dart';
import '../../../attendance/presentation/pages/teacher_home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/auth_state.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../splash/presentation/pages/splash_page.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          switch (state.status) {
            case AuthStatus.initializing:
              return const SplashPage();
            case AuthStatus.authenticated:
              return _homeFor(state.user!);
            case AuthStatus.unauthenticated:
              return const LoginPage();
          }
        },
      ),
    );
  }

  Widget _homeFor(AppUser user) {
    switch (user.role) {
      case UserRole.pending:
        return const PendingApprovalPage();
      case UserRole.admin:
        return const AdminHomePage();
      case UserRole.teacher:
        return TeacherHomePage(teacherId: user.uid);
      case UserRole.student:
        // مؤقتًا: هنعمل شاشة المخدوم في الخطوة الجاية
        return HomePage(title: user.role.label);
    }
  }
}
