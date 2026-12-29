import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepr/core/config/app_version.dart';
import 'package:keepr/core/database/app_database.dart';

void main() {
  test('AppVersion stays strictly in sync with pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml must declare SemVer+build');
    expect(match!.group(1), AppVersion.version);
    expect(int.parse(match.group(2)!), AppVersion.buildNumber);
    expect('${match.group(1)}+${match.group(2)}', AppVersion.fullVersion);
  });

  test('offline backup JSON includes appVersion and schemaVersion', () async {
    final db = AppDatabase(NativeDatabase.memory());
    try {
      final raw = await db.exportBackupJson();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['appVersion'], AppVersion.fullVersion);
      expect(decoded['schemaVersion'], db.schemaVersion);
    } finally {
      await db.close();
    }
  });
}
