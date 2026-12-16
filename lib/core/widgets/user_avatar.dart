import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';

/// صورة رمزية بالحروف الأولى من الاسم (أو أيقونة لو مفيش اسم)
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 22});

  final String? name;
  final double radius;

  String get _initials {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return '?';
    String first(String s) => String.fromCharCode(s.runes.first);
    final parts = trimmed.split(RegExp(r'\s+'));
    final result = parts.length == 1
        ? first(parts.first)
        : first(parts[0]) + first(parts[1]);
    return result.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      child: AppText(
        _initials,
        style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.bold),
      ),
    );
  }
}