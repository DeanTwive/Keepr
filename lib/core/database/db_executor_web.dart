import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Web on-device SQLite executor preferring per-tab IndexedDB
/// (`unsafeIndexedDb`) over `sharedIndexedDb`, avoiding Chrome SharedWorker
/// lock stalls across reloads and debug restarts while keeping IndexedDB persistence.
QueryExecutor createDefaultExecutor() {
  return DatabaseConnection.delayed(
    Future(() async {
      final probed = await WasmDatabase.probe(
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
        databaseName: 'keepr_local_db',
      );

      final available = probed.availableStorages;
      final preferred = available.contains(
            WasmStorageImplementation.unsafeIndexedDb,
          )
          ? WasmStorageImplementation.unsafeIndexedDb
          : available.contains(WasmStorageImplementation.opfsLocks)
          ? WasmStorageImplementation.opfsLocks
          : available.isNotEmpty
          ? available.first
          : WasmStorageImplementation.inMemory;

      return probed.open(preferred, 'keepr_local_db');
    }),
  );
}
