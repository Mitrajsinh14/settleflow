import 'dart:convert';
import 'dart:io';

import '../domain/models.dart';
import 'seed_data.dart';

/// Offline-first repository abstraction. Easily backed by local JSON,
/// SQLite/Drift, or synced with a remote backend later.
abstract class LedgerRepository {
  Future<LedgerSnapshot> load();
  Future<void> save(LedgerSnapshot snapshot);
  Future<void> reset();
}

class InMemoryLedgerRepository implements LedgerRepository {
  InMemoryLedgerRepository([LedgerSnapshot? initial])
      : _snapshot = initial ?? SeedData.create();

  LedgerSnapshot _snapshot;

  @override
  Future<LedgerSnapshot> load() async => _snapshot;

  @override
  Future<void> save(LedgerSnapshot snapshot) async {
    _snapshot = snapshot;
  }

  @override
  Future<void> reset() async {
    _snapshot = SeedData.create();
  }
}

/// Lightweight local JSON file repository requiring zero native plugins.
class LocalJsonLedgerRepository implements LedgerRepository {
  LocalJsonLedgerRepository({String? filePath})
      : _filePath = filePath ?? '${Directory.systemTemp.path}/settleflow_ledger_v1.json';

  final String _filePath;

  @override
  Future<LedgerSnapshot> load() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        final seed = SeedData.create();
        await save(seed);
        return seed;
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return LedgerSnapshot.fromJson(decoded);
    } catch (_) {
      final seed = SeedData.create();
      return seed;
    }
  }

  @override
  Future<void> save(LedgerSnapshot snapshot) async {
    final file = File(_filePath);
    final encoder = const JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(snapshot.toJson()));
  }

  @override
  Future<void> reset() async {
    final seed = SeedData.create();
    await save(seed);
  }
}
