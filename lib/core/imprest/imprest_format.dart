import 'package:intl/intl.dart';
import 'package:imprest_cash/utils/extensions/amount_extensions.dart';

/// Display formatting shared by Imprest screens.
abstract final class ImprestFormat {
  static final _date = DateFormat('dd-MM-yyyy');
  static final _dateTime = DateFormat('dd-MM-yyyy hh:mm a');

  /// Amount with the pool's precision; the symbol is optional.
  static String money(double? value, {int precision = 2, String? symbol}) {
    if (value == null) return '-';
    return value.formatAmount(precision: precision, symbol: symbol, includeSymbol: symbol != null);
  }

  static String date(DateTime? value) => value == null ? '-' : _date.format(value);

  static String dateTime(DateTime? value) => value == null ? '-' : _dateTime.format(value);

  static String text(String? value) => (value == null || value.trim().isEmpty) ? '-' : value;
}
