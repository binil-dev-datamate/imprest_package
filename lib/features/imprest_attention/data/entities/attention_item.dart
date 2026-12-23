import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

/// `AttentionItemDto.type` (API doc section 2).
enum AttentionType {
  fundingSignaturePending('FundingSignaturePending'),
  lowCashInBox('LowCashInBox'),
  pendingPoolChange('PendingPoolChange'),
  pendingCashRequests('PendingCashRequests'),
  waitingBillsToVerify('WaitingBillsToVerify'),
  returnedBillsToFix('ReturnedBillsToFix'),
  closedAwaitingCoveringNote('ClosedAwaitingCoveringNote'),
  signedReadyForRefill('SignedReadyForRefill'),
  pendingDuesRequests('PendingDuesRequests'),
  overdueAdvances('OverdueAdvances'),
  yearEndWarning('YearEndWarning'),
  unknown('');

  const AttentionType(this.wire);
  final String wire;
}

/// One alert from `GET /api/v1/imprest/attention` (`AttentionItemDto`).
class AttentionItem extends Equatable {
  const AttentionItem({
    required this.type,
    required this.level,
    required this.title,
    required this.message,
    required this.count,
    this.amount,
    this.relatedIds = const [],
  });

  factory AttentionItem.fromJson(Map<String, dynamic> j) => AttentionItem(
        type: readEnum(j['type'], AttentionType.values, AttentionType.unknown, (e) => e.wire),
        level: readEnum(j['severity'], AlertLevel.values, AlertLevel.info, (e) => e.wire),
        title: readString(j['title']),
        message: readString(j['message']),
        count: readInt(j['count']),
        amount: readDoubleOrNull(j['amount']),
        relatedIds: (j['relatedIds'] is List ? j['relatedIds'] as List : const []).map(readInt).toList(),
      );

  final AttentionType type;

  /// `Info`, `Warning` or `Critical`.
  final AlertLevel level;
  final String title;
  final String message;
  final int count;
  final double? amount;
  final List<int> relatedIds;

  @override
  List<Object?> get props => [type, count, amount, relatedIds];
}

/// `AttentionSummaryDto`. [poolId] is null when the branch has no open pool.
class AttentionSummary extends Equatable {
  const AttentionSummary({this.poolId, this.poolName, required this.items});

  factory AttentionSummary.fromJson(Map<String, dynamic> j) => AttentionSummary(
        poolId: readIntOrNull(j['poolId']),
        poolName: readStringOrNull(j['poolName']),
        items: readList(j['items']).map(AttentionItem.fromJson).toList(),
      );

  final int? poolId;
  final String? poolName;
  final List<AttentionItem> items;

  @override
  List<Object?> get props => [poolId, items];
}
