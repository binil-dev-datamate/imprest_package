import 'package:flutter/material.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Dialog title row used by every Imprest dialog: 16 px w600 title and a
/// close (×) button on the right. The close button pops with no result,
/// exactly like Cancel or Esc.
class ImprestDialogTitle extends StatelessWidget {
  const ImprestDialogTitle(this.title, {super.key});

  final String title;

  /// AlertDialog padding that suits this title (the × sits near the corner).
  static const titlePadding = EdgeInsets.fromLTRB(24, 16, 12, 0);
  static const contentPadding = EdgeInsets.fromLTRB(24, 12, 24, 8);
  static const actionsPadding = EdgeInsets.fromLTRB(24, 8, 24, 20);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          withSemanticsId(
            ImprestIds.dialogClose,
            IconButton(
              tooltip: 'Close (Esc)',
              icon: const Icon(Icons.close, size: 20, color: AppColors.textGreyColor),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      );
}
