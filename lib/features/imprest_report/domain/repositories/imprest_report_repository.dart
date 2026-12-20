import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';

abstract class ImprestReportRepository {
  Future<Either<Failure, PoolStatement>> statement(int poolId, {DateTime? from, DateTime? to});
  Future<Either<Failure, PoolRegister>> register(int poolId, {String? status, int? requesterUserId, DateTime? from, DateTime? to});

  /// Proposed endpoints (O8).
  Future<Either<Failure, AuditPage>> audit(int poolId, AuditQuery query);
}
