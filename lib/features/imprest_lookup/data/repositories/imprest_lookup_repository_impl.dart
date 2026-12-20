import 'package:imprest_cash/core/api_error_type.dart';
import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:injectable/injectable.dart';

/// Dropdown data from the existing Accounting endpoints (API doc 1.1: no
/// Imprest master-data endpoints exist). Each needs the matching Accounting
/// read permission at the gateway. Cached per company and branch.
@LazySingleton(as: ImprestLookupRepository)
class ImprestLookupRepositoryImpl implements ImprestLookupRepository {
  ImprestLookupRepositoryImpl(this._api, this._session);

  final ImprestApiClient _api;
  final HostSessionStore _session;
  final Map<String, List<LookupItem>> _cache = {};

  @override
  Future<Either<Failure, List<LookupItem>>> fetch(LookupKind kind) async {
    final session = _session.session;
    if (session == null) return Left(Failure('The Accounting session has not started yet.', ApiErrorType.unauthorized));
    final cacheKey = '${session.companyId}/${session.branchId}/${kind.name}';
    final cached = _cache[cacheKey];
    if (cached != null) return Right(cached);

    final companyId = session.companyId;
    final branchId = session.branchId;
    final result = await guardImprestCall(() async {
      switch (kind) {
        case LookupKind.assetAccounts:
        case LookupKind.expenseAccounts:
          final data = await _api.get(ImprestEndpoints.accountsSelect, query: {
            'companyId': companyId,
            'branchId': branchId,
            'scheduleTypes': [kind == LookupKind.assetAccounts ? 'ASSET' : 'EXPENSE'],
          });
          return _rows(data).where((a) => readBool(a['isActive'], true)).map(_account).toList();
        case LookupKind.books:
          final data = await _api.get(ImprestEndpoints.booksSelect(branchId), query: {
            'types': ['CASH', 'BANK'],
          });
          return _rows(data).map(_book).where((b) => b.bookType != BookType.unknown).toList();
        case LookupKind.costCentres:
          final data = await _api.get(ImprestEndpoints.costCentresSelect, query: {'companyId': companyId});
          return _rows(data).map((j) => LookupItem(id: readInt(j['id']), name: readString(j['name']))).toList();
        case LookupKind.instruments:
          final data = await _api.get(ImprestEndpoints.instrumentsSelect(companyId));
          return _rows(data)
              .map((j) => LookupItem(
                  id: readInt(j['id']),
                  name: readString(j['name']),
                  code: readStringOrNull(j['code']),
                  type: readStringOrNull(j['instrumentType'])))
              .toList();
        case LookupKind.users:
          final data = await _api.get(ImprestEndpoints.usersSelect);
          return _rows(data).map((j) => LookupItem(id: readInt(j['id']), name: readString(j['name']))).toList();
      }
    });
    result.fold((_) {}, (items) => _cache[cacheKey] = items);
    return result;
  }

  /// Accounting select endpoints return a list, or `{items: [...]}` for accounts.
  static List<Map<String, dynamic>> _rows(dynamic data) => data is Map ? readList(data['items']) : readList(data);

  static LookupItem _account(Map<String, dynamic> j) => LookupItem(
        id: readInt(j['id']),
        name: readString(j['name']),
        code: readStringOrNull(j['primaryCode']),
        type: readStringOrNull(j['scheduleType']),
      );

  static LookupItem _book(Map<String, dynamic> j) {
    final type = readString(j['bookType']).toUpperCase();
    return LookupItem(
      id: readInt(j['id']),
      name: readString(j['name']),
      bookType: BookType.values.firstWhere((b) => b.wire == type, orElse: () => BookType.unknown),
    );
  }
}
