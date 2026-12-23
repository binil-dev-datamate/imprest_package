import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';

abstract class ImprestAttentionRepository {
  Future<Either<Failure, AttentionSummary>> summary();
}
