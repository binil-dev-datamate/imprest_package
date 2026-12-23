import 'package:uuid/uuid.dart';

class IdempotencyContext {
  final String key;
  final String timestamp;
  const IdempotencyContext(this.key, this.timestamp);
}

class IdempotencyManager {
  IdempotencyManager._();

  static final IdempotencyManager instance = IdempotencyManager._();

  static const Uuid _uuid = Uuid();

  IdempotencyContext create() {
    return IdempotencyContext(
      _uuid.v4(),
      DateTime.now().toIso8601String(),
    );
  }
}
