import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:attendance/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../attendance/domain/entities/attendance_sheet.dart';
import '../../../attendance/presentation/widgets/attendance_widgets.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';

Future<void> _pickRange(BuildContext context, ReportsState state) async {
  final picked = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2020),
    lastDate: DateTime.now(),
    initialDateRange: DateTimeRange(start: state.from, end: state.to),
  );
  if (picked != null && context.mounted) {
    context.read<ReportsCubit>().setRange(picked.start, picked.end);
  }
}

/// تاب التقارير عند المدير (من غير Scaffold، لإنه جوه الشريط السفلي)
class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReportsCubit, ReportsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: BlocBuilder<ReportsCubit, ReportsState>(
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(state.status),
            child: _content(context, state),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ReportsState state) {
    switch (state.status) {
      case ReportsStatus.loading:
        return const LoadingView();
      case ReportsStatus.failure:
        return const ErrorView(message: 'Could not load reports.');
      case ReportsStatus.ready:
        return Column(
          children: [
            AnimatedAppear(child: _FiltersCard(state: state)),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(
                  key: ValueKey(_resultsKey(state)),
                  child: _results(context, state),
                ),
              ),
            ),
          ],
        );
    }
  }

  /// بيتغيّر لما الفصل أو الفترة تتغيّر، فالنتايج تتبدّل بحركة ناعمة
  String _resultsKey(ReportsState state) {
    if (state.selectedClassId == null) return 'none';
    if (state.isLoadingReport) return 'loading';
    return '${state.selectedClassId}|${dateKey(state.from)}|${dateKey(state.to)}';
  }

  Widget _results(BuildContext context, ReportsState state) {
    if (state.selectedClassId == null) {
      return const EmptyView(
        icon: Icons.bar_chart,
        title: 'Choose a class',
        message: 'Pick a class above to see its attendance report.',
      );
    }
    if (state.isLoadingReport) return const LoadingView();
    if (state.sessions == 0) {
      return const EmptyView(
        icon: Icons.event_busy,
        title: 'No attendance recorded',
        message: 'Nothing was recorded in this period. Try a wider date range.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        AnimatedAppear(
          child: AttendanceSummaryCard(
            stats: state.totals,
            subtitle: '${state.sessions} sessions',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: AppText(
            'Students (${state.rows.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final (index, row) in state.rows.indexed)
          AnimatedAppear(
            index: index + 1,
            child: _StudentRow(
              name: row.name,
              present: row.stats.presentCount,
              late: row.stats.lateCount,
              absent: row.stats.absentCount,
              total: row.stats.total,
              absencePercent: row.stats.absencePercent,
            ),
          ),
      ],
    );
  }
}

/// كارت الفلاتر: الفصل والفترة
class _FiltersCard extends StatelessWidget {
  const _FiltersCard({required this.state});

  final ReportsState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText('Class', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            DropdownButton<String>(
              isExpanded: true,
              value: state.selectedClassId,
              hint: const AppText('Choose a class'),
              underline: const SizedBox.shrink(),
              items: [
                for (final c in state.classes)
                  DropdownMenuItem(value: c.id, child: AppText(c.name)),
              ],
              onChanged: (id) {
                if (id != null) context.read<ReportsCubit>().selectClass(id);
              },
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(Icons.date_range, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    '${dateKey(state.from)}  →  ${dateKey(state.to)}',
                  ),
                ),
                TextButton(
                  onPressed: () => _pickRange(context, state),
                  child: const AppText('Change'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// كارت مخدوم في التقرير: الاسم والعدّادات ونسبة الغياب بشريط بيتحرك
class _StudentRow extends StatelessWidget {
  const _StudentRow({
    required this.name,
    required this.present,
    required this.late,
    required this.absent,
    required this.total,
    required this.absencePercent,
  });

  final String name;
  final num present;
  final num late;
  final num absent;
  final num total;
  final num absencePercent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasData = total != 0;
    final fraction = hasData
        ? (absencePercent / 100).clamp(0.0, 1.0).toDouble()
        : 0.0;
    // اللون بيتدرّج من الأزرق (غياب قليل) للأحمر (غياب كتير)
    final color = Color.lerp(scheme.primary, scheme.error, fraction)!;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 700);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(name: name, radius: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(name, style: text.titleSmall),
                      AppText(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'حاضر $present • متأخر $late • غائب $absent'
                            : 'Present $present • Late $late • Absent $absent',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppText(
                  hasData ? '$absencePercent%' : '—',
                  style: text.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (hasData) ...[
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraction),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: color,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AppText(
                'Absence rate',
                style: text.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
