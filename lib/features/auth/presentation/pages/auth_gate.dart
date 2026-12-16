import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/features/admin/presentation/pages/admin_home_page.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:attendance/features/auth/presentation/pages/pending_approval_page.dart';
import 'package:attendance/features/auth/presentation/pages/suspended_page.dart';
import 'package:attendance/features/student/presentation/pages/student_home_page.dart';
import '../../../attendance/presentation/pages/teacher_home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/auth_state.dart';
import '../../../splash/presentation/pages/splash_page.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      // اتوقف وهو جوه التطبيق: اقفل أي صفحات مفتوحة فوق الشاشة الرئيسية
      listenWhen: (previous, current) =>
          previous.user?.suspended != true && current.user?.suspended == true,
      listener: (context, state) =>
          Navigator.of(context).popUntil((route) => route.isFirst),
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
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
      ),
    );
  }

  Widget _homeFor(AppUser user) {
    if (user.suspended) return const SuspendedPage();
    switch (user.role) {
      case UserRole.pending:
        return PendingApprovalPage(user: user);
      case UserRole.admin:
        return const AdminHomePage();
      case UserRole.teacher:
        return TeacherHomePage(teacherId: user.uid);
      case UserRole.student:
        return StudentHomePage(student: user);
    }
  }
}
