import 'dart:typed_data';
import 'package:imprest_cash/utils/file_saver/windows_native_file_saver.dart';
import 'package:imprest_cash/utils/logger/app_logger.dart';
import 'file_saver_factory.dart';
import 'i_file_saver.dart';

/// Service for saving CSV files in a platform-independent way
class CSVSaveService {
  // Private constructor
  CSVSaveService._internal() : _fileSaver = FileSaverFactory.createFileSaver();

  // Static private instance
  static final CSVSaveService _instance = CSVSaveService._internal();

  // Public factory constructor
  factory CSVSaveService() => _instance;

  final IFileSaver _fileSaver;

  /// Saves a CSV file with the given data
  /// 
  /// [bytes] The CSV file content as bytes
  /// [fileName] Name for the saved file
  /// Returns true if save was successful, false otherwise
  Future<bool> saveCsv(Uint8List bytes, String fileName) async {
    try {
      AppLogger.instance.i("Downloading CSV");
      return _fileSaver.savePdf(bytes, fileName, FileExtensions.csv);
    } catch (e) {
      AppLogger.instance.e(e.toString());
      return false;
    }
  }
}
