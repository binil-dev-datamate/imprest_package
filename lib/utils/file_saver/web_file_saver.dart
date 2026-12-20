import 'dart:html' as html;
import 'dart:typed_data';
import 'package:imprest_cash/utils/file_saver/windows_native_file_saver.dart';

import 'i_file_saver.dart';

IFileSaver createPlatformFileSaver() => WebFileSaver();

/// Web implementation of IFileSaver
class WebFileSaver implements IFileSaver {
  @override
  Future<bool> savePdf(Uint8List bytes, String fileName, FileExtensions extension ) async {
    return _triggerBrowserDownload(bytes, setFileName(fileName, extension));
  }

  @override
  Future<bool> saveFile(Uint8List bytes, String fileName) async {
    return _triggerBrowserDownload(bytes, fileName);
  }

  Future<bool> _triggerBrowserDownload(Uint8List bytes, String downloadName) async {
    try {
      final blob = html.Blob([bytes]);
      final blobUrl = html.Url.createObjectUrlFromBlob(blob);

      final anchor = html.AnchorElement()
        ..href = blobUrl
        ..download = downloadName;

      anchor.click();

      html.Url.revokeObjectUrl(blobUrl);

      return true;
    } catch (e) {
      print('Error saving file: $e');
      return false;
    }
  }
}
