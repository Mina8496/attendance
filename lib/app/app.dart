import 'package:attendance/core/l10n/app_text.dart';
import 'dart:async';
import 'dart:developer' as developer;

import 'package:attendance/features/auth/data/datasources/users_remote_data_source.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/routes/app_routes.dart';
import '../core/l10n/app_language.dart';
import '../core/theme/app_theme.dart';
import '../core/update/update_gate.dart';
import '../core/utils/offline_writes.dart';
import '../features/auth/data/datasources/auth_remote_data_source.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({super.key});

  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  static const _offlineMessage =
      'You are offline. Your changes are saved on this device '
      'and will sync automatically.';

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool? _offline;

  @override
  void initState() {
    super.initState();
    // نستنى أول frame عشان الـ ScaffoldMessenger يبقى اتبنى
    WidgetsBinding.instance.addPostFrameCallback((_) => _startWatching());
  }

  Future<void> _startWatching() async {
    final connectivity = Connectivity();
    _subscription = connectivity.onConnectivityChanged.listen(_onConnectivity);
    final current = await connectivity.checkConnectivity();
    _onConnectivity(current);
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    if (!mounted) return;
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (offline == _offline) return;
    final wasOffline = _offline ?? false;
    _offline = offline;

    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger.hideCurrentMaterialBanner();

    if (offline) {
      messenger.showMaterialBanner(
        MaterialBanner(
          leading: const Icon(Icons.cloud_off),
          content: const AppText(_offlineMessage),
          actions: [
            TextButton(
              onPressed: messenger.hideCurrentMaterialBanner,
              child: const AppText('OK'),
            ),
          ],
        ),
      );
    } else if (wasOffline && SyncTracker.queuedWrites > 0) {
      unawaited(_announceSync(messenger));
    }
  }

  /// النت رجع وفيه تعديلات مستنية: نقول للمستخدم، وبعدين نأكد لما تتبعت كلها
  Future<void> _announceSync(ScaffoldMessengerState messenger) async {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: AppText('Back online. Syncing your changes...'),
        ),
      );
    try {
      await FirebaseFirestore.instance.waitForPendingWrites();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: AppText('All changes are synced.')),
        );
    } catch (error, stackTrace) {
      developer.log('Sync error', error: error, stackTrace: stackTrace);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AuthRepository>(
      create: (_) {
        return AuthRepositoryImpl(
          FirebaseAuthRemoteDataSource(),
          FirestoreUsersRemoteDataSource(),
        );
      },
      child: BlocProvider(
        create: (context) => AuthCubit(context.read<AuthRepository>()),
        child: ValueListenableBuilder<Locale>(
          valueListenable: AppLanguage.instance.locale,
          builder: (context, locale, _) => MaterialApp.router(
            scaffoldMessengerKey: _messengerKey,
            routerConfig: AppRouter.router,
            title: 'Attendance',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            builder: (context, child) =>
                UpdateGate(child: child ?? const SizedBox.shrink()),
            locale: locale,
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
          ),
        ),
      ),
    );
  }
}
