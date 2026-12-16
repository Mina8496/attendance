import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/widgets/animated_appear.dart';
import 'package:attendance/core/widgets/state_views.dart';
import 'package:attendance/core/widgets/user_avatar.dart';
import 'package:attendance/features/admin/data/repositories/users_admin_repository_impl.dart';
import 'package:attendance/features/admin/presentation/cubit/users_cubit.dart';
import 'package:attendance/features/admin/presentation/cubit/users_state.dart';
import 'package:attendance/features/auth/data/datasources/users_remote_data_source.dart';
import 'package:attendance/features/auth/domain/entities/app_user.dart';
import 'package:attendance/features/auth/domain/entities/user_role.dart';
import 'package:attendance/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../classes/data/datasources/classes_remote_data_source.dart';
import '../../../classes/data/repositories/classes_repository_impl.dart';
import '../../../classes/presentation/cubit/classes_cubit.dart';
import '../../../classes/presentation/pages/classes_page.dart';
import '../../../membership/presentation/widgets/student_form_dialog.dart';
import '../../../reports/data/datasources/reports_remote_data_source.dart';
import '../../../reports/data/repositories/reports_repository_impl.dart';
import '../../../reports/presentation/cubit/reports_cubit.dart';
import '../../../reports/presentation/pages/reports_page.dart';

/// شاشة المدير: شريط تنقل سفلي (Users / Classes / Reports).
/// الـ Cubits هنا بتتعمل أول ما كل تاب يتفتح، وبتفضل عايشة طول ما المدير جوه.
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => UsersCubit(
            UsersAdminRepositoryImpl(FirestoreUsersRemoteDataSource()),
          ),
        ),
        BlocProvider(
          create: (_) => ClassesCubit(
            ClassesRepositoryImpl(FirestoreClassesRemoteDataSource()),
          ),
        ),
        BlocProvider(
          create: (_) => ReportsCubit(
            classes: ClassesRepositoryImpl(FirestoreClassesRemoteDataSource()),
            users: UsersAdminRepositoryImpl(FirestoreUsersRemoteDataSource()),
            reports: ReportsRepositoryImpl(FirestoreReportsRemoteDataSource()),
          ),
        ),
      ],
      child: const _AdminShell(),
    );
  }
}

class _AdminShell extends StatefulWidget {
  const _AdminShell();

  @override
  State<_AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<_AdminShell> {
  static const _titles = ['Users', 'Classes', 'Reports'];

  int _index = 0;

  // التابات اللي اتفتحت: بنبنيها أول مرة بس وبعدها بتفضل محفوظة
  final _visited = <int>{0};

  void _select(int index) {
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _UsersTab(),
      const ClassesTab(),
      const ReportsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: AppText(_titles[_index], key: ValueKey(_index)),
        ),
        actions: [
          const LanguagePickerButton(),
          IconButton(
            onPressed: () => context.read<AuthCubit>().signOut(),
            icon: const Icon(Icons.logout),
            tooltip: AppText.translate(context, 'Sign out'),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < pages.length; i++)
            _visited.contains(i)
                ? _TabFade(selected: i == _index, child: pages[i])
                : const SizedBox.shrink(),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => showAddClassDialog(context),
              icon: const Icon(Icons.add),
              label: const AppText('Add class'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: AppText.translate(context, 'Users'),
          ),
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            selectedIcon: Icon(Icons.class_),
            label: AppText.translate(context, 'Classes'),
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: AppText.translate(context, 'Reports'),
          ),
        ],
      ),
    );
  }
}

/// بيخلي التاب يظهر بالتدريج لما نختاره
class _TabFade extends StatelessWidget {
  const _TabFade({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: selected ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// تاب Users
// ---------------------------------------------------------------------------

class _UsersTab extends StatelessWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context) {
    return BlocListener<UsersCubit, UsersState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: AppText(state.errorMessage!)));
      },
      child: BlocBuilder<UsersCubit, UsersState>(
        builder: (context, state) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(state.status),
            child: _content(state),
          ),
        ),
      ),
    );
  }

  Widget _content(UsersState state) {
    switch (state.status) {
      case UsersStatus.loading:
        return const LoadingView();
      case UsersStatus.failure:
        return const ErrorView(message: 'Could not load users.');
      case UsersStatus.loaded:
        if (state.users.isEmpty) {
          return const EmptyView(
            icon: Icons.people_outline,
            title: 'No users yet',
            message: 'New accounts will appear here.',
          );
        }
        return _UsersList(users: state.users);
    }
  }
}

enum _UserFilter {
  all('All'),
  waiting('Waiting'),
  teachers('Teachers'),
  students('Students'),
  suspended('Suspended');

  const _UserFilter(this.label);

  final String label;

  bool matches(AppUser user) => switch (this) {
    _UserFilter.all => true,
    _UserFilter.waiting => user.role == UserRole.pending,
    _UserFilter.teachers => user.role == UserRole.teacher,
    _UserFilter.students => user.role == UserRole.student,
    _UserFilter.suspended => user.suspended,
  };
}

/// القايمة + البحث + التصفية.
/// كلمة البحث والتصفية حالة شاشة بسيطة، فمحطوطين في State عادي.
class _UsersList extends StatefulWidget {
  const _UsersList({required this.users});

  final List<AppUser> users;

  @override
  State<_UsersList> createState() => _UsersListState();
}

class _UsersListState extends State<_UsersList> {
  final _controller = TextEditingController();
  String _query = '';
  _UserFilter _filter = _UserFilter.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matchesQuery(AppUser user) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      user.displayName,
      user.email,
      user.phone,
    ].any((v) => v != null && v.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.users
        .where((u) => _filter.matches(u) && _matchesQuery(u))
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _controller,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: AppText.translate(
                context,
                'Search by name, email or phone',
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: AppText.translate(context, 'Clear'),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final filter in _UserFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: AppText(
                      '${AppText.translate(context, filter.label)} (${widget.users.where(filter.matches).length})',
                    ),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(_filter),
              child: visible.isEmpty
                  ? const EmptyView(
                      icon: Icons.search_off,
                      title: 'No users found',
                      message: 'Try a different search or filter.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: visible.length,
                      itemBuilder: (context, index) => AnimatedAppear(
                        index: index,
                        child: _UserTile(user: visible[index]),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

String _roleLabel(UserRole role) =>
    role == UserRole.pending ? 'Waiting' : role.label;

(Color, Color) _roleColors(ColorScheme s, UserRole role) => switch (role) {
  UserRole.admin => (s.primary, s.onPrimary),
  UserRole.teacher => (s.primaryContainer, s.onPrimaryContainer),
  UserRole.student => (s.secondaryContainer, s.onSecondaryContainer),
  UserRole.pending => (s.tertiaryContainer, s.onTertiaryContainer),
};

/// شريحة الدور الملوّنة (ومعاها سهم لو ينفع تتغيّر)
class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role, this.showArrow = false});

  final UserRole role;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _roleColors(
      Theme.of(context).colorScheme,
      role,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            _roleLabel(role),
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          if (showArrow)
            Icon(Icons.arrow_drop_down, size: 18, color: foreground),
        ],
      ),
    );
  }
}

enum _UserAction { edit, suspend, reactivate }

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final AppUser user;

  // الأدوار اللي المدير يقدر يديها من التطبيق (admin بيتعمل من Console بس)
  static const _assignable = [
    UserRole.pending,
    UserRole.teacher,
    UserRole.student,
  ];

  Future<void> _confirmSuspend(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText('Suspend account'),
        content: AppText(
          'Suspend "${user.displayName ?? user.email ?? AppText.translate(context, 'this user')}"? '
          'They will be locked out of the app until you reactivate the '
          'account. Their classes and attendance records are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const AppText('Suspend'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<UsersCubit>().setSuspended(user.uid, true);
    }
  }

  void _onAction(BuildContext context, _UserAction action) {
    switch (action) {
      case _UserAction.edit:
        showStudentFormDialog(context, editing: user);
      case _UserAction.suspend:
        _confirmSuspend(context);
      case _UserAction.reactivate:
        context.read<UsersCubit>().setSuspended(user.uid, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final waiting = user.role == UserRole.pending;

    final Color? cardColor;
    if (user.suspended) {
      cardColor = scheme.errorContainer.withValues(alpha: 0.35);
    } else if (waiting) {
      cardColor = scheme.tertiaryContainer.withValues(alpha: 0.35);
    } else {
      cardColor = null;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: cardColor,
      child: ListTile(
        leading: UserAvatar(name: user.displayName),
        title: AppText(
          user.displayName ?? 'No name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(user.contact, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (user.suspended)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: AppText(
                  'Suspended',
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (user.role == UserRole.admin)
              const _RoleChip(role: UserRole.admin)
            else
              PopupMenuButton<UserRole>(
                tooltip: AppText.translate(context, 'Change role'),
                initialValue: user.role,
                onSelected: (role) {
                  if (role != user.role) {
                    context.read<UsersCubit>().changeRole(user.uid, role);
                  }
                },
                itemBuilder: (context) => [
                  for (final role in _assignable)
                    PopupMenuItem(
                      value: role,
                      child: AppText(_roleLabel(role)),
                    ),
                ],
                child: _RoleChip(role: user.role, showArrow: true),
              ),
            PopupMenuButton<_UserAction>(
              tooltip: AppText.translate(context, 'More options'),
              onSelected: (action) => _onAction(context, action),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: _UserAction.edit,
                  child: AppText('Edit details'),
                ),
                if (user.role != UserRole.admin)
                  if (user.suspended)
                    const PopupMenuItem(
                      value: _UserAction.reactivate,
                      child: AppText('Reactivate account'),
                    )
                  else
                    const PopupMenuItem(
                      value: _UserAction.suspend,
                      child: AppText('Suspend account'),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
