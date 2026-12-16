import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:attendance/features/membership/data/repositories/firestore_membership_repository.dart';
import 'package:attendance/features/membership/presentation/cubit/student_classes_cubit.dart';
import 'package:attendance/features/membership/presentation/widgets/student_classes_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// شاشة الحساب الجديد: يختار فصله (لحد فصلين) ويستنى موافقة الخادم أو المدير.
class PendingApprovalPage extends StatelessWidget {
  const PendingApprovalPage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentClassesCubit(
        student: user,
        repository: FirestoreMembershipRepository(),
        maxRequests: kMaxPendingRequests,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const AppText('مرحبًا'),
          actions: [
            const LanguagePickerButton(),
            IconButton(
              onPressed: () => context.read<AuthCubit>().signOut(),
              icon: const Icon(Icons.logout),
              tooltip: AppText.translate(context, 'Sign out'),
            ),
          ],
        ),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.hourglass_top, size: 48),
                  SizedBox(height: 12),
                  AppText(
                    'حسابك لسه مستني موافقة الخدمة',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  AppText(
                    'اختار فصلك، وأول ما الخادم يوافق هتتحول الشاشة لوحدها.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const Expanded(child: StudentClassesTab(isPending: true)),
          ],
        ),
      ),
    );
  }
}
