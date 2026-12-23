import 'dart:typed_data';
import 'package:imprest_cash/utils/file_saver/windows_native_file_saver.dart';
import 'package:imprest_cash/utils/logger/app_logger.dart';

import 'file_saver_factory.dart';
import 'i_file_saver.dart';

/// Service for saving PDF files in a platform-independent way
class PdfSaveService {
  final IFileSaver _fileSaver;

  PdfSaveService() : _fileSaver = FileSaverFactory.createFileSaver();

  /// Saves a PDF file with the given data
  ///
  /// [bytes] The PDF file content as bytes
  /// [fileName] Name for the saved file
  /// Returns true if save was successful, false otherwise
  Future<bool> savePdf(Uint8List bytes, String fileName) async {
    try {
      AppLogger.instance.i("Downloading file");
      return _fileSaver.savePdf(bytes, fileName,FileExtensions.pdf);
    } catch (e) {
      AppLogger.instance.e(e.toString());
      return false;
    }
  }
}
