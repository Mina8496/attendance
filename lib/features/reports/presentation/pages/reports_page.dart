import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../admin/data/repositories/users_admin_repository_impl.dart';
import '../../../attendance/domain/entities/attendance_sheet.dart';
import '../../../attendance/presentation/widgets/attendance_widgets.dart';
import '../../../auth/data/datasources/users_remote_data_source.dart';
import '../../../classes/data/datasources/classes_remote_data_source.dart';
import '../../../classes/data/repositories/classes_repository_impl.dart';
import '../../data/datasources/reports_remote_data_source.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReportsCubit(
        classes: ClassesRepositoryImpl(FirestoreClassesRemoteDataSource()),
        users: UsersAdminRepositoryImpl(FirestoreUsersRemoteDataSource()),
        reports: ReportsRepositoryImpl(FirestoreReportsRemoteDataSource()),
      ),
      child: const _ReportsView(),
    );
  }
}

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

class _ReportsView extends StatelessWidget {
  const _ReportsView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReportsCubit, ReportsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Reports')),
        body: BlocBuilder<ReportsCubit, ReportsState>(
          builder: (context, state) {
            switch (state.status) {
              case ReportsStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case ReportsStatus.failure:
                return const Center(child: Text('Could not load reports.'));
              case ReportsStatus.ready:
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: state.selectedClassId,
                        hint: const Text('Choose a class'),
                        items: [
                          for (final c in state.classes)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: (id) {
                          if (id != null) {
                            context.read<ReportsCubit>().selectClass(id);
                          }
                        },
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.date_range),
                      title: Text('${dateKey(state.from)}  →  ${dateKey(state.to)}'),
                      trailing: TextButton(
                        onPressed: () => _pickRange(context, state),
                        child: const Text('Change'),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(child: _results(context, state)),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  Widget _results(BuildContext context, ReportsState state) {
    if (state.selectedClassId == null) {
      return const Center(child: Text('Choose a class to see its report.'));
    }
    if (state.isLoadingReport) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.sessions == 0) {
      return const Center(child: Text('No attendance recorded in this period.'));
    }
    return ListView(
      children: [
        AttendanceSummaryCard(
          stats: state.totals,
          subtitle: '${state.sessions} sessions',
        ),
        for (final row in state.rows)
          ListTile(
            title: Text(row.name),
            subtitle: Text(
              'Present ${row.stats.presentCount} • '
              'Late ${row.stats.lateCount} • '
              'Absent ${row.stats.absentCount}',
            ),
            trailing: Text(
              row.stats.total == 0 ? '—' : '${row.stats.absencePercent}%',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
      ],
    );
  }
}