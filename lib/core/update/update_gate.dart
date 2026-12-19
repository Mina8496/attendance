import 'dart:developer' as developer;

import 'package:attendance/core/l10n/app_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// هل لازم المستخدم يحدّث؟ (بنقارن رقم الـ build بس)
/// لو minBuild مش موجود يبقى مفيش تحديث إجباري.
bool isUpdateRequired({required int currentBuild, required int? minBuild}) {
  if (minBuild == null) return false;
  return currentBuild < minBuild;
}

typedef UpdateCheckResult = ({bool required, String url});

/// بيفحص التحديث قبل أي صفحة في التطبيق.
/// لو الفحص فشل (مفيش نت مثلاً) بندخّل المستخدم عادي عشان الـ offline يفضل شغال.
class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  late final Future<UpdateCheckResult> _check = _runCheck();

  Future<UpdateCheckResult> _runCheck() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;

      final doc = await FirebaseFirestore.instance
          .doc('config/app')
          .get()
          .timeout(const Duration(seconds: 5));

      final data = doc.data();
      final minBuild = (data?['minBuild'] as num?)?.toInt();
      final url = (data?['updateUrl'] as String?) ?? '';

      return (
        required: isUpdateRequired(
          currentBuild: currentBuild,
          minBuild: minBuild,
        ),
        url: url,
      );
    } catch (error, stackTrace) {
      developer.log(
        'Update check failed',
        error: error,
        stackTrace: stackTrace,
      );
      return (required: false, url: '');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UpdateCheckResult>(
      future: _check,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final result = snapshot.data!;
        if (result.required) {
          return _ForceUpdatePage(url: result.url);
        }
        return widget.child;
      },
    );
  }
}

class _ForceUpdatePage extends StatelessWidget {
  const _ForceUpdatePage({required this.url});

  final String url;

  Future<void> _openLink() async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.system_update, size: 72),
                const SizedBox(height: 16),
                DefaultTextStyle.merge(
                  style: textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                  child: const AppText('Update required'),
                ),
                const SizedBox(height: 8),
                DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  child: AppText(
                    url.isEmpty
                        ? 'A new version is available. Please contact the admin to get it.'
                        : 'A new version is available. Please update to continue.',
                  ),
                ),
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _openLink,
                    icon: const Icon(Icons.download),
                    label: const AppText('Download update'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}