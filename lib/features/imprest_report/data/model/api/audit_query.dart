import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';

/// Query for `GET /pools/{poolId}/audit` (API doc 4G).
class AuditQuery {
  const AuditQuery({this.page = 1, this.limit = 50, this.entityType, this.actorUserId, this.from, this.to});

  final int page;

  /// 1 to 200.
  final int limit;
  final AuditEntityType? entityType;

  /// 0 selects the automated "System" entries.
  final int? actorUserId;
  final DateTime? from;
  final DateTime? to;

  /// Null values are dropped by the API client; dates go as `yyyy-MM-dd`.
  Map<String, dynamic> toQuery() => {
        'page': page,
        'limit': limit,
        'entityType': entityType?.wire,
        'actorUserId': actorUserId,
        'fromDate': from,
        'toDate': to,
      };
}
