import 'package:attendance/features/admin/data/repositories/users_admin_repository_impl.dart';
import 'package:attendance/features/admin/presentation/cubit/users_cubit.dart';
import 'package:attendance/features/admin/presentation/cubit/users_state.dart';
import 'package:attendance/features/auth/data/datasources/users_remote_data_source.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import '../../../membership/presentation/widgets/student_form_dialog.dart';
import '../../../classes/presentation/pages/classes_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => UsersCubit(
        UsersAdminRepositoryImpl(FirestoreUsersRemoteDataSource()),
      ),
      child: const _AdminView(),
    );
  }
}

class _AdminView extends StatelessWidget {
  const _AdminView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<UsersCubit, UsersState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Users'),
          actions: [
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ReportsPage()),
              ),
              icon: const Icon(Icons.bar_chart),
              tooltip: 'Reports',
            ),
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ClassesPage()),
              ),
              icon: const Icon(Icons.class_),
              tooltip: 'Classes',
            ),
            IconButton(
              onPressed: () => context.read<AuthCubit>().signOut(),
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
            ),
          ],
        ),
        body: BlocBuilder<UsersCubit, UsersState>(
          builder: (context, state) {
            switch (state.status) {
              case UsersStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case UsersStatus.failure:
                return const Center(child: Text('Could not load users.'));
              case UsersStatus.loaded:
                if (state.users.isEmpty) {
                  return const Center(child: Text('No users yet.'));
                }
                return ListView.separated(
                  itemCount: state.users.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) =>
                      _UserTile(user: state.users[index]),
                );
            }
          },
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final AppUser user;

  // الأدوار اللي المدير يقدر يديها من التطبيق (admin بيتعمل من Console بس)
  static const _assignable = [
    UserRole.pending,
    UserRole.teacher,
    UserRole.student,
  ];

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        user.role == UserRole.pending ? Icons.hourglass_top : Icons.person,
      ),
      title: Text(user.displayName ?? 'No name'),
      subtitle: Text(user.contact),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit details',
            onPressed: () => showStudentFormDialog(context, editing: user),
          ),
          if (user.role == UserRole.admin)
            const Chip(label: Text('Admin'))
          else
            DropdownButton<UserRole>(
              value: user.role,
              items: [
                for (final r in _assignable)
                  DropdownMenuItem(value: r, child: Text(r.label)),
              ],
              onChanged: (role) {
                if (role != null && role != user.role) {
                  context.read<UsersCubit>().changeRole(user.uid, role);
                }
              },
            ),
        ],
      ),
    );
  }
}
