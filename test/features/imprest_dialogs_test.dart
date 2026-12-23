import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/dialog_box.dart';
import 'package:imprest_cash/theme/app_theme.dart';

/// Pumps a button that opens [open] and records what the dialog returned.
Future<List<Object?>> _pumpOpener(WidgetTester tester, Future<Object?> Function(BuildContext) open) async {
  final results = <Object?>[];
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.accountingTheme,
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await open(context)),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  testWidgets('input dialog has a close button that dismisses without a result', (tester) async {
    final results = await _pumpOpener(
      tester,
      (context) => showImprestInputDialog(context, title: 'Issue cash', message: 'Hand cash over.', confirmLabel: 'Issue cash'),
    );
    expect(find.byTooltip('Close (Esc)'), findsOneWidget);

    await tester.tap(find.byTooltip('Close (Esc)'));
    await tester.pumpAndSettle();

    expect(find.text('Hand cash over.'), findsNothing);
    expect(results, [null]);
  });

  testWidgets('custom confirm box: Esc cancels and does not confirm', (tester) async {
    final results = await _pumpOpener(
      tester,
      (context) => showDialog<bool>(
        context: context,
        builder: (ctx) => DialogBox.custom(
          heading: 'Post refill',
          messageText: 'Post this refill?',
          actions: [AppPrimaryButton(label: 'Post refill', onPressed: () => Navigator.of(ctx).pop(true))],
        ),
      ),
    );
    expect(find.byTooltip('Close (Esc)'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Post this refill?'), findsNothing);
    expect(results, [null]);
  });

  testWidgets('outlined button is square-cornered like the primary button', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.accountingTheme,
      home: Scaffold(body: AppOutlinedButton(label: 'Cancel', onPressed: () {})),
    ));
    final button = tester.widget<ButtonStyleButton>(find.byWidgetPredicate((w) => w is ButtonStyleButton));
    final shape = button.style!.shape!.resolve(<WidgetState>{}) as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(6));
  });
}
