import 'dart:typed_data';
import 'package:imprest_cash/utils/file_saver/windows_native_file_saver.dart';
import 'i_file_saver.dart';

IFileSaver createPlatformFileSaver() => WindowsFileSaver();

/// Windows implementation of IFileSaver
class WindowsFileSaver implements IFileSaver {
  @override
  Future<bool> savePdf(Uint8List bytes, String fileName, FileExtensions extension) async {
    try {
      final saver = WindowsNativeFileSaver();
      String? lastUsedFolder = await saver.getLastUsedFolder();

      bool success = await saver.saveFileWithLastDirAndAutoRename(
        bytes: bytes,
        baseFileName: setFileName(fileName, extension),
        lastUsedDirectory: lastUsedFolder,
        extension: extension,
      );

      if (success) {
        return true;
      }
      return false;
    } catch (e) {
      print('Error saving PDF: $e');
      return false;
    }
  }

  @override
  Future<bool> saveFile(Uint8List bytes, String fileName) async {
    try {
      final saver = WindowsNativeFileSaver();
      final lastUsedFolder = await saver.getLastUsedFolder();

      // Native dialog uses the full default name (including extension).
      // FileExtensions is unused for naming here but required by the existing API.
      return await saver.saveFileWithLastDirAndAutoRename(
        bytes: bytes,
        baseFileName: fileName,
        lastUsedDirectory: lastUsedFolder,
        extension: FileExtensions.pdf,
      );
    } catch (e) {
      print('Error saving file: $e');
      return false;
    }
  }
}
