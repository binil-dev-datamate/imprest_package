import 'dart:typed_data';

import 'package:imprest_cash/utils/logger/app_logger.dart';

import 'file_saver_factory.dart';
import 'i_file_saver.dart';

/// Saves arbitrary files using the original filename (keeps extension).
class FileSaveService {
  final IFileSaver _fileSaver;

  FileSaveService() : _fileSaver = FileSaverFactory.createFileSaver();

  Future<bool> saveFile(Uint8List bytes, String fileName) async {
    try {
      AppLogger.instance.i('Downloading file: $fileName');
      return _fileSaver.saveFile(bytes, fileName);
    } catch (e) {
      AppLogger.instance.e(e.toString());
      return false;
    }
  }
}
