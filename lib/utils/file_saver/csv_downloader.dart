// ignore_for_file: use_build_context_synchronously

import 'package:imprest_cash/utils/extensions/context_extensions.dart';
import 'package:imprest_cash/utils/file_saver/csv_save_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void downloadCsv(Uint8List data, String fileName, BuildContext context) async {
  final CSVSaveService csvSaveService = CSVSaveService();
  bool isSaved = await csvSaveService.saveCsv(data, fileName);
  try {
    if (isSaved) {
      context.showSuccessSnackBar(message: "$fileName saved in downloads!");
    } else {}
  } catch (e) {
    context.showFailureSnackBar(message: "Failed to download csv :${e.toString()}");
  }
}
