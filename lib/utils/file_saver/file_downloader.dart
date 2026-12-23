// ignore_for_file: use_build_context_synchronously

import 'package:imprest_cash/utils/extensions/context_extensions.dart';
import 'package:imprest_cash/utils/file_saver/file_save_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void downloadFile(Uint8List data, String fileName, BuildContext context) async {
  final fileSaveService = FileSaveService();
  try {
    final isSaved = await fileSaveService.saveFile(data, fileName);
    if (isSaved) {
      context.showSuccessSnackBar(message: '$fileName saved in downloads!');
    }
  } catch (e) {
    context.showFailureSnackBar(
      message: 'Failed to download file: ${e.toString()}',
    );
  }
}
