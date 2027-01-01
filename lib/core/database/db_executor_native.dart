import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Native (Android, iOS, desktop) on-device SQLite executor (<5ms open).
QueryExecutor createDefaultExecutor() {
  return driftDatabase(name: 'keepr_local_db');
}
