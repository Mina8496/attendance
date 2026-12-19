import 'package:attendance/core/update/update_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isUpdateRequired', () {
    test('required when current build is lower than minBuild', () {
      expect(isUpdateRequired(currentBuild: 1, minBuild: 2), isTrue);
    });

    test('not required when builds are equal', () {
      expect(isUpdateRequired(currentBuild: 2, minBuild: 2), isFalse);
    });

    test('not required when current build is higher', () {
      expect(isUpdateRequired(currentBuild: 5, minBuild: 2), isFalse);
    });

    test('not required when minBuild is missing', () {
      expect(isUpdateRequired(currentBuild: 1, minBuild: null), isFalse);
    });
  });
}