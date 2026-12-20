import 'dart:typed_data';

import 'package:imprest_cash/utils/file_saver/windows_native_file_saver.dart';

/// Interface for saving files across different platforms
abstract class IFileSaver {
  /// Saves a PDF file with the given byte data
  ///
  /// [bytes] The PDF file data as bytes
  /// [fileName] The name to save the file as
  /// Returns true if save was successful, false otherwise
  Future<bool> savePdf(Uint8List bytes, String fileName, FileExtensions extension);

  /// Saves arbitrary file bytes using [fileName] as-is (keeps original extension).
  Future<bool> saveFile(Uint8List bytes, String fileName);
}
