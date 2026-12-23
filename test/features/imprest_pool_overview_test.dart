import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_balance_card.dart';
import 'package:imprest_cash/shared/imprest/imprest_posting_dialog.dart';
import 'package:imprest_cash/theme/app_theme.dart';

PoolDetail _pool(String status) => PoolDetail.fromJson({
      'id': 1,
      'name': 'Pool -1',
      'status': status,
      'decimalPrecision': 2,
      'balance': {
        'fixedAmount': 25000,
        'cashInBox': 0,
        'cashWithPeople': 0,
        'pendingDues': 0,
        'billsNotYetRefilled': 0,
      },
    });

void main() {
  testWidgets('balance card hides the mismatch check for a draft pool', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PoolBalanceCard(pool: _pool('Draft')))));
    expect(find.textContaining('Parts do not add up'), findsNothing);
  });

  testWidgets('balance card flags the mismatch for an active pool', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PoolBalanceCard(pool: _pool('Active')))));
    expect(find.textContaining('Parts do not add up'), findsOneWidget);
  });

  testWidgets('posting dialog shows the journal to be posted', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.accountingTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPostingDialog(
              context,
              title: 'Fund the pool',
              message: 'Moves 25,000.00 into the pool.',
              confirmLabel: 'Fund pool',
              bookType: BookType.cash,
              instruments: const [],
              entries: const [
                PostingEntry(debit: true, account: 'Imprest Advance', amount: '25,000.00'),
                PostingEntry(debit: false, account: 'Main Cash', amount: '25,000.00'),
              ],
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Journal to be posted'), findsOneWidget);
    expect(find.text('Dr'), findsOneWidget);
    expect(find.text('Cr'), findsOneWidget);
    expect(find.text('Imprest Advance'), findsOneWidget);
    expect(find.text('Main Cash'), findsOneWidget);
    expect(find.text('25,000.00'), findsNWidgets(2));
  });
}
