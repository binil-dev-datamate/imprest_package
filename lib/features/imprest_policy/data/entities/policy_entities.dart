import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/network/json_read.dart';

/// `PersonLimitDto`.
class PersonLimit extends Equatable {
  const PersonLimit({required this.id, required this.poolId, required this.userId, required this.userName, required this.limitAmount, this.setBy, this.setAt});

  factory PersonLimit.fromJson(Map<String, dynamic> j) => PersonLimit(
        id: readInt(j['id']),
        poolId: readInt(j['poolId']),
        userId: readInt(j['userId']),
        userName: readString(j['userName']),
        limitAmount: readDouble(j['limitAmount']),
        setBy: readIntOrNull(j['setBy']),
        setAt: readTimestamp(j['setAtUtc']),
      );

  final int id;
  final int poolId;
  final int userId;
  final String userName;
  final double limitAmount;
  final int? setBy;
  final DateTime? setAt;

  @override
  List<Object?> get props => [id, userId, limitAmount, setAt];
}

/// `PoolPolicyDetailDto`. [lowBalanceAlertPercent] and [settlementDueDays]
/// are proposed additions (DESIGN.md O8, decision D22); null until the
/// backend adds them, in which case the screen shows the 20% / 7 day defaults.
class PoolPolicy extends Equatable {
  const PoolPolicy({
    required this.poolId,
    required this.currencyCode,
    required this.decimalPrecision,
    required this.perExpenseLimit,
    required this.defaultPersonLimit,
    required this.personLimits,
    this.lowBalanceAlertPercent,
    this.settlementDueDays,
    this.requireFullCycleClosure = false,
    this.updatedBy,
    this.updatedAt,
  });

  factory PoolPolicy.fromJson(Map<String, dynamic> j) => PoolPolicy(
        poolId: readInt(j['poolId']),
        currencyCode: readString(j['currencyCode']),
        decimalPrecision: readInt(j['decimalPrecision'], 2),
        perExpenseLimit: readDouble(j['perExpenseLimit']),
        defaultPersonLimit: readDouble(j['defaultPersonLimit']),
        lowBalanceAlertPercent: readIntOrNull(j['lowBalanceAlertPercent']),
        settlementDueDays: readIntOrNull(j['settlementDueDays']),
        requireFullCycleClosure: readBool(j['requireFullCycleClosure']),
        updatedBy: readIntOrNull(j['updatedBy']),
        updatedAt: readTimestamp(j['updatedAtUtc']),
        personLimits: readList(j['personLimits']).map(PersonLimit.fromJson).toList(),
      );

  static const defaultLowBalancePercent = 20;
  static const defaultSettlementDays = 7;

  final int poolId;
  final String currencyCode;
  final int decimalPrecision;
  final double perExpenseLimit;
  final double defaultPersonLimit;
  final int? lowBalanceAlertPercent;
  final int? settlementDueDays;

  /// When true a Regular refill needs every request settled first.
  final bool requireFullCycleClosure;
  final int? updatedBy;
  final DateTime? updatedAt;
  final List<PersonLimit> personLimits;

  @override
  List<Object?> get props => [poolId, perExpenseLimit, defaultPersonLimit, lowBalanceAlertPercent, settlementDueDays, requireFullCycleClosure, personLimits, updatedAt];
}
