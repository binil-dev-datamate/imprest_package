import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_voucher/presentation/view_model/imprest_voucher_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

/// Shows a voucher PDF (funding, change, cash issue, invoice, refill) or a
/// bill attachment, with print (Alt + P) and save (Alt + D).
class VoucherViewerView extends StatelessWidget {
  const VoucherViewerView.voucher({super.key, required VoucherType type, required int id})
      : _type = type,
        _id = id,
        _billId = null,
        _title = null;

  const VoucherViewerView.attachment({super.key, required int billId, required int attachmentId, required String title})
      : _type = null,
        _id = attachmentId,
        _billId = billId,
        _title = title;

  final VoucherType? _type;
  final int _id;
  final int? _billId;
  final String? _title;

  String get title => _title ?? _type!.label;
  String get fileName => _title ?? '${_type!.wire}-$_id.pdf';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = getIt<ImprestVoucherCubit>();
        _type != null ? cubit.loadVoucher(_type, _id) : cubit.loadAttachment(_billId!, _id);
        return cubit;
      },
      child: Builder(builder: (context) {
        final cubit = context.read<ImprestVoucherCubit>();
        Future<void> print() async {
          final s = cubit.state;
          if (s is VoucherLoaded && s.isPdf) await Printing.layoutPdf(onLayout: (_) async => s.bytes, name: title);
        }

        void save() => cubit.save(fileName);

        return ImprestPage(
          title: title,
          semanticsId: ImprestIds.voucherViewer,
          groupedShortcuts: {
            ...ImprestPage.altShortcut(LogicalKeyboardKey.keyP, print),
            ...ImprestPage.altShortcut(LogicalKeyboardKey.keyD, save),
          },
          actions: [
            withSemanticsId(
              ImprestIds.voucherPrint,
              IconButton(tooltip: 'Print (Alt + P)', icon: const Icon(Icons.print_outlined), onPressed: print),
            ),
            withSemanticsId(
              ImprestIds.voucherDownload,
              IconButton(tooltip: 'Save (Alt + D)', icon: const Icon(Icons.download_outlined), onPressed: save),
            ),
          ],
          body: BlocConsumer<ImprestVoucherCubit, ImprestVoucherState>(
            listener: (context, state) {
              if (state is VoucherSaved) showImprestSuccess(context, 'Saved ${state.fileName}');
              if (state is VoucherSaveFailure) showImprestFailure(context, state.failure);
            },
            buildWhen: (_, s) => s is VoucherLoading || s is VoucherLoaded || s is VoucherFailure,
            builder: (context, state) {
              if (state is VoucherFailure) {
                return CustomErrorWidget(
                  message: state.failure.message,
                  errorType: state.failure.reason,
                  onRetry: () => _type != null ? cubit.loadVoucher(_type, _id) : cubit.loadAttachment(_billId!, _id),
                );
              }
              if (state is! VoucherLoaded) return const Center(child: CircularProgressIndicator());
              return state.isPdf
                  ? SfPdfViewer.memory(state.bytes)
                  : InteractiveViewer(child: Center(child: Image.memory(state.bytes, semanticLabel: title)));
            },
          ),
        );
      }),
    );
  }
}
