import 'package:attendance/core/l10n/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('translates complete and parameterized Arabic copy', (
    tester,
  ) async {
    late String translated;
    late String arabicSource;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) {
            translated = AppText.translate(context, 'Join requests: Grade 4');
            arabicSource = AppText.translate(context, 'مرحبًا');
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(translated, 'طلبات الانضمام: Grade 4');
    expect(arabicSource, 'مرحبًا');
  });

  testWidgets('translates Arabic source copy when English is selected', (
    tester,
  ) async {
    late String translated;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) {
            translated = AppText.translate(context, 'نظام غياب وحضور كامل');
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(translated, 'Full attendance management system');
  });
}
