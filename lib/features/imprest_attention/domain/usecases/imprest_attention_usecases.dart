import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/repositories/imprest_attention_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestAttentionUsecases {
  ImprestAttentionUsecases(this._repository);

  final ImprestAttentionRepository _repository;

  /// Alerts the server already filtered for this user (permissions, R1),
  /// critical first, then warnings, then information.
  Future<Either<Failure, List<AttentionItem>>> items() async {
    final result = await _repository.summary();
    return result.map((summary) {
      final list = summary.items.where((i) => i.type != AttentionType.unknown).toList();
      int rank(AttentionItem i) => switch (i.level) { AlertLevel.critical => 0, AlertLevel.warning => 1, _ => 2 };
      list.sort((a, b) => rank(a).compareTo(rank(b)));
      return list;
    });
  }
}
