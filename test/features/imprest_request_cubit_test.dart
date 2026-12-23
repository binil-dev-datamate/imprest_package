import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/domain/repositories/imprest_request_repository.dart';
import 'package:imprest_cash/features/imprest_request/domain/usecases/imprest_request_usecases.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view_model/imprest_request_cubit.dart';

/// Hand-written fake: answers `create` from a queue and records the keys.
class _FakeRequestRepository implements ImprestRequestRepository {
  final keys = <String>[];
  final answers = <Either<Failure, RequestDetail>>[];

  @override
  Future<Either<Failure, RequestDetail>> create(CreateRequestReq req, String idempotencyKey) async {
    keys.add(idempotencyKey);
    return answers.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeLookupRepository implements ImprestLookupRepository {
  @override
  Future<Either<Failure, List<LookupItem>>> fetch(LookupKind kind) async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  const req = CreateRequestReq(amount: 500, purpose: 'Courier charges', departmentCostCentreId: 3);
  final created = RequestDetail.fromJson(const {'id': 1, 'number': 'IMP-REQ-1', 'status': 'Pending', 'amount': 500});
  late _FakeRequestRepository repo;
  late ImprestRequestCubit cubit;

  setUp(() {
    repo = _FakeRequestRepository();
    cubit = ImprestRequestCubit(ImprestRequestUsecases(repo), ImprestLookupUsecases(_FakeLookupRepository()));
  });
  tearDown(() => cubit.close());

  test('retry after a network failure reuses the idempotency key', () async {
    repo.answers
      ..add(Left(Failure('Offline', ApiErrorType.networkError)))
      ..add(Right(created));
    await cubit.create(req);
    expect(cubit.state, isA<RequestActionFailure>());
    await cubit.create(req);
    expect(cubit.state, isA<RequestActionSuccess>());
    expect(repo.keys.toSet(), hasLength(1));
  });

  test('a new key is used once the server has answered', () async {
    repo.answers
      ..add(Left(Failure('Limit exceeded', ApiErrorType.validationError, code: 'PERSON_LIMIT_EXCEEDED')))
      ..add(Right(created));
    await cubit.create(req);
    await cubit.create(req);
    expect(repo.keys.toSet(), hasLength(2));
  });

  test('client validation fails before any call', () async {
    await cubit.create(const CreateRequestReq(amount: 0, purpose: 'Courier', departmentCostCentreId: 3));
    final state = cubit.state as RequestActionFailure;
    expect(state.failure.code, 'CLIENT_VALIDATION');
    expect(repo.keys, isEmpty);
  });
}
