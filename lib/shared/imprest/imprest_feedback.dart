import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/shared/widgets/snackbar.dart';

/// Validation and business-rule failures show as alerts; other failures
/// open the standard error dialog (same split as accounting_package).
void showImprestFailure(BuildContext context, Failure failure) {
  showCustomSnackBar(
    context: context,
    message: failure.message,
    type: failure.isUserFixable ? SnackBarType.alert : SnackBarType.failure,
  );
}

void showImprestSuccess(BuildContext context, String message) =>
    showCustomSnackBar(context: context, message: message, type: SnackBarType.success);

/// Amount input: digits with up to [decimals] decimal places.
List<TextInputFormatter> amountInputFormatters({int decimals = 2}) => [
      FilteringTextInputFormatter.allow(RegExp(decimals == 0 ? r'^\d*' : '^\\d*\\.?\\d{0,$decimals}')),
    ];

double? parseAmount(String text) => double.tryParse(text.trim().replaceAll(',', ''));
