import 'package:imprest_cash/theme/colors.dart';
import 'package:flutter/material.dart';

class UiHelpers {
  static TextStyle? reportScheduleHeadStyle(BuildContext context, {bool isBold = true}) => Theme.of(context).textTheme.bodySmall?.copyWith(
        color: AppColors.reportsScheduleRowColor,
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      );

  static TextStyle? reportAccountHeadStyle(BuildContext context, {bool isBold = false}) => Theme.of(context).textTheme.bodySmall?.copyWith(
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      );
  static TextStyle? reportHeadingStyle(BuildContext context, {Color? color}) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.bold, color: color ?? Colors.black,);

  static Widget horizontalDivider({double height = 1.0, double indent = 0.0, double endIndent = 0.0, Color color = Colors.black}) {
    return Container(
      margin: EdgeInsets.only(left: indent, right: endIndent),
      height: height,
      width: double.infinity,
      color: color,
    );
  }
}
