import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/features/attendance/domain/entities/attendance_stats.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/attendance_status.dart';

class AttendanceStatusIcon extends StatelessWidget {
  const AttendanceStatusIcon(this.status, {super.key});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    AttendanceStatus.present => const Icon(
      Icons.check_circle,
      color: Colors.green,
    ),
    AttendanceStatus.late => const Icon(Icons.schedule, color: Colors.orange),
    AttendanceStatus.absent => const Icon(Icons.cancel, color: Colors.red),
  };
}

/// كارت فيه نسبة الغياب وعدّادات الحضور (بيتستخدم في شاشة المخدوم والتقارير)
class AttendanceSummaryCard extends StatelessWidget {
  const AttendanceSummaryCard({super.key, required this.stats, this.subtitle});

  final AttendanceStats stats;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AppText('Absence rate', style: textTheme.titleMedium),
            AppText('${stats.absencePercent}%', style: textTheme.headlineLarge),
            if (subtitle != null) AppText(subtitle!),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Count(label: 'Present', value: stats.presentCount),
                _Count(label: 'Late', value: stats.lateCount),
                _Count(label: 'Absent', value: stats.absentCount),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppText('$value', style: Theme.of(context).textTheme.titleLarge),
        AppText(label),
      ],
    );
  }
}