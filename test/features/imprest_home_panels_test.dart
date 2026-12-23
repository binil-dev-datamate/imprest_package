import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/repositories/imprest_attention_repository.dart';
import 'package:imprest_cash/features/imprest_attention/domain/usecases/imprest_attention_usecases.dart';
import 'package:imprest_cash/features/imprest_attention/presentation/view/components/attention_panel.dart';
import 'package:imprest_cash/features/imprest_attention/presentation/view_model/imprest_attention_cubit.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/domain/repositories/imprest_pool_repository.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_balance_tiles.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_attention_tile.dart';
import 'package:imprest_cash/shared/imprest/imprest_split_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_stat_tile.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Answers getCurrentPool from a queue.
class _FakePoolRepository implements ImprestPoolRepository {
  final answers = <Either<Failure, PoolDetail>>[];

  @override
  Future<Either<Failure, PoolDetail>> getCurrentPool() async => answers.removeAt(0);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeLookupRepository implements ImprestLookupRepository {
  @override
  Future<Either<Failure, List<LookupItem>>> fetch(LookupKind kind) async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Answers summary() from a queue.
class _FakeAttentionRepository implements ImprestAttentionRepository {
  final answers = <Either<Failure, AttentionSummary>>[];

  @override
  Future<Either<Failure, AttentionSummary>> summary() async => answers.removeAt(0);
}

PoolDetail _pool({double cashInBox = 6000, double fixedAmount = 10000, String status = 'Active'}) => PoolDetail.fromJson({
      'id': 1,
      'name': 'KPU Petty Cash',
      'status': status,
      'decimalPrecision': 2,
      'balance': {
        'fixedAmount': fixedAmount,
        'cashInBox': cashInBox,
        'cashWithPeople': 2500,
        'pendingDues': 500,
        'billsNotYetRefilled': 1000,
        'openRequestCount': 3,
        'waitingBillCount': 2,
        'unsignedClosedRequestCount': 0,
        'unrefilledSignedInvoiceCount': 1,
      },
    });

const _item = AttentionItem(
  type: AttentionType.waitingBillsToVerify,
  level: AlertLevel.warning,
  title: 'Bills to check',
  message: '2 bills are waiting',
  count: 2,
);

final _networkDown = Failure('Offline', ApiErrorType.networkError);

/// Records every state the cubit emits.
List<S> _record<S>(Stream<S> stream, List<S> into) {
  stream.listen(into.add);
  return into;
}

Future<void> _pump(WidgetTester tester, Widget child, {double width = 900}) => tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: SizedBox(width: width, child: child))),
    ));

void main() {
  group('ImprestPoolCubit.loadPool(silent)', () {
    late _FakePoolRepository repo;
    late ImprestPoolCubit cubit;

    setUp(() {
      repo = _FakePoolRepository();
      cubit = ImprestPoolCubit(ImprestPoolUsecases(repo), ImprestLookupUsecases(_FakeLookupRepository()));
    });
    tearDown(() => cubit.close());

    test('first load shows the loading state even when silent', () async {
      repo.answers.add(Right(_pool()));
      final states = _record(cubit.stream, <ImprestPoolState>[]);
      await cubit.loadPool(silent: true);
      await Future<void>.delayed(Duration.zero);
      expect(states.first, isA<PoolLoading>());
      expect(cubit.state, isA<PoolLoaded>());
    });

    test('a silent refresh with a pool on screen emits no loading state', () async {
      repo.answers
        ..add(Right(_pool()))
        ..add(Right(_pool(cashInBox: 5000, fixedAmount: 9000)));
      await cubit.loadPool();
      final states = _record(cubit.stream, <ImprestPoolState>[]);
      await cubit.loadPool(silent: true);
      await Future<void>.delayed(Duration.zero);
      expect(states.whereType<PoolLoading>(), isEmpty);
      expect((cubit.state as PoolLoaded).pool.balance.cashInBox, 5000);
    });

    test('a failed silent refresh keeps the pool on screen', () async {
      repo.answers
        ..add(Right(_pool()))
        ..add(Left(_networkDown));
      await cubit.loadPool();
      await cubit.loadPool(silent: true);
      expect(cubit.state, isA<PoolLoaded>());
    });

    test('a non-silent load still shows the failure', () async {
      repo.answers
        ..add(Right(_pool()))
        ..add(Left(_networkDown));
      await cubit.loadPool();
      await cubit.loadPool();
      expect(cubit.state, isA<PoolLoadFailure>());
    });
  });

  group('ImprestAttentionCubit.load(silent)', () {
    late _FakeAttentionRepository repo;
    late ImprestAttentionCubit cubit;

    setUp(() {
      repo = _FakeAttentionRepository();
      cubit = ImprestAttentionCubit(ImprestAttentionUsecases(repo));
    });
    tearDown(() => cubit.close());

    test('a silent refresh with items on screen emits no loading state', () async {
      repo.answers
        ..add(const Right(AttentionSummary(items: [_item])))
        ..add(const Right(AttentionSummary(items: [])));
      await cubit.load();
      final states = _record(cubit.stream, <ImprestAttentionState>[]);
      await cubit.load(silent: true);
      await Future<void>.delayed(Duration.zero);
      expect(states.whereType<AttentionLoading>(), isEmpty);
      expect((cubit.state as AttentionLoaded).items, isEmpty);
    });

    test('a failed silent refresh keeps the items', () async {
      repo.answers
        ..add(const Right(AttentionSummary(items: [_item])))
        ..add(Left(_networkDown));
      await cubit.load();
      await cubit.load(silent: true);
      expect((cubit.state as AttentionLoaded).items, hasLength(1));
    });
  });

  testWidgets('status chip text is 12 px', (tester) async {
    await _pump(tester, ImprestStatusChip.pool(PoolStatus.active));
    final text = tester.widget<Text>(find.text(PoolStatus.active.label));
    expect(text.style?.fontSize, 12);
  });

  testWidgets('attention tile shows its parts, the level stripe, and opens on tap', (tester) async {
    var opened = 0;
    await _pump(
      tester,
      ImprestAttentionTile(
        level: AlertLevel.critical,
        count: 4,
        title: 'Overdue advances',
        message: 'Older than 7 days',
        amount: '1,200.00',
        onTap: () => opened++,
      ),
    );
    expect(find.text('Overdue advances'), findsOneWidget);
    expect(find.text('Older than 7 days'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1,200.00'), findsOneWidget);
    final stripe = tester.widget<Container>(find.byKey(const ValueKey('attention-stripe')));
    expect(stripe.color, AppColors.statusRejected);
    await tester.tap(find.text('Overdue advances'));
    expect(opened, 1);
  });

  testWidgets('pool tiles show the four figures', (tester) async {
    final opened = <String>[];
    await _pump(tester, PoolBalanceTiles(pool: _pool(), onOpen: opened.add));
    expect(find.byType(ImprestStatTile), findsNWidgets(4));
    expect(find.text('Cash in box'), findsOneWidget);
    expect(find.text('60% of fixed'), findsOneWidget);
    expect(find.byType(ImprestShortcutCard), findsNWidgets(4));
    expect(find.textContaining('not the fixed amount'), findsNothing);
  });

  testWidgets('split bar has one segment per non-zero part', (tester) async {
    await _pump(tester, PoolBalanceTiles(pool: _pool()));
    expect(find.byType(ImprestSplitBar), findsOneWidget);
    final box = tester.getSize(find.byKey(const ValueKey('split-Cash in box')));
    final bar = tester.getSize(find.byType(ImprestSplitBar));
    expect(box.width, closeTo(bar.width * 0.6, 1));
  });

  testWidgets('pool tiles flag parts that do not add up', (tester) async {
    await _pump(tester, PoolBalanceTiles(pool: _pool(cashInBox: 5000)));
    expect(find.textContaining('not the fixed amount'), findsOneWidget);
  });

  testWidgets('a draft pool shows the not-funded note instead of the warning', (tester) async {
    await _pump(tester, PoolBalanceTiles(pool: _pool(cashInBox: 0, status: 'Draft')));
    expect(find.textContaining('Not funded yet'), findsOneWidget);
    expect(find.textContaining('not the fixed amount'), findsNothing);
    expect(find.byType(ImprestSplitBar), findsNothing);
    expect(find.textContaining('% of fixed'), findsNothing);
  });

  testWidgets('attention panel shows "All caught up" when empty', (tester) async {
    final repo = _FakeAttentionRepository()..answers.add(const Right(AttentionSummary(items: [])));
    final cubit = ImprestAttentionCubit(ImprestAttentionUsecases(repo));
    await cubit.load();
    await _pump(tester, BlocProvider.value(value: cubit, child: const AttentionPanel()));
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Nothing is waiting for you.'), findsOneWidget);
  });

  testWidgets('pool tiles wrap to 2 x 2 below 720 px', (tester) async {
    await _pump(tester, PoolBalanceTiles(pool: _pool()), width: 500);
    final first = tester.getTopLeft(find.text('Cash in box'));
    final third = tester.getTopLeft(find.text('Pending dues'));
    expect(third.dy, greaterThan(first.dy));
  });
}
