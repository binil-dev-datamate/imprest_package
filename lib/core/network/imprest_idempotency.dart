import 'package:imprest_cash/core/network/idempotency_manager.dart';

/// Keeps one `Idempotency-Key` per pending money write, so a retry after a
/// timeout reuses the key and the server does not post twice. Clear the key
/// once the server has answered (success or a business error).
class ImprestIdempotency {
  final Map<String, String> _keys = {};

  String keyFor(String operation) => _keys.putIfAbsent(operation, () => IdempotencyManager.instance.create().key);

  void clear(String operation) => _keys.remove(operation);
}
