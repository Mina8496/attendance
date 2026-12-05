import 'package:attendance/features/admin/data/repositories/users_admin_repository_impl.dart';
import 'package:attendance/features/admin/presentation/cubit/users_cubit.dart';
import 'package:attendance/features/admin/presentation/cubit/users_state.dart';
import 'package:attendance/features/auth/data/datasources/users_remote_data_source.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import '../../../classes/presentation/pages/classes_page.dart';
import '../../../membership/presentation/widgets/student_form_dialog.dart';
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
                return _UsersList(users: state.users);
            }
          },
        ),
      ),
    );
  }
}

/// القايمة + مربع البحث.
/// كلمة البحث هنا حالة شاشة بسيطة (مش بيانات)، فمحطوطة في State عادي
/// ومش محتاجين نغيّر الـ Cubit.
class _UsersList extends StatefulWidget {
  const _UsersList({required this.users});

  final List<AppUser> users;

  @override
  State<_UsersList> createState() => _UsersListState();
}

class _UsersListState extends State<_UsersList> {
  String _query = '';

  /// البحث بالاسم أو الإيميل أو التليفون
  List<AppUser> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.users;
    return widget.users
        .where(
          (u) => [
            u.displayName,
            u.email,
            u.phone,
          ].any((v) => v != null && v.toLowerCase().contains(q)),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search by name, email or phone',
            ),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const Center(child: Text('No users found.'))
              : ListView.separated(
                  itemCount: visible.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) =>
                      _UserTile(user: visible[index]),
                ),
        ),
      ],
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
