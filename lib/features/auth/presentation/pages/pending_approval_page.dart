import 'package:flutter/material.dart';

class PendingApprovalPage extends StatelessWidget {
  const PendingApprovalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hourglass_top, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'حسابك لسه مستني موافقة امين الخدمة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'أول ما يتفعّل حسابك هتتحول الشاشة لوحدها.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // OutlinedButton(
                //   onPressed: () => context.read<AuthCubit>().signOut(),
                //   child: const Text('تسجيل الخروج'),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
