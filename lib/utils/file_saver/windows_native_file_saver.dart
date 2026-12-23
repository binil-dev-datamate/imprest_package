import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

enum FileExtensions { csv, pdf, xlsx }

String setExtension(FileExtensions extension) {
  switch (extension) {
    case FileExtensions.csv:
      return "csv";
    case FileExtensions.pdf:
      return "pdf";
    case FileExtensions.xlsx:
      return "xlsx";
  }
}

String setFileName(String fileName, FileExtensions extension) {
  final ext = '.${extension.name}';
  if (fileName.toLowerCase().endsWith(ext)) {
    return fileName;
  }
  return '$fileName$ext';
}

class WindowsNativeFileSaver {
  final String _kLastUsedFolderKey = 'last_used_folder_path';
  final String _kLastUsedFileName = 'last_used_file_name';


  /// Save the folder path persistently
  Future<void> saveLastUsedFolder(String folderPath) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastUsedFolderKey, folderPath);
  }

  /// Get the saved folder path, or null if not set
  Future<String?> getLastUsedFolder() async {
    final prefs = await SharedPreferences.getInstance();
    final fileName = prefs.getString(_kLastUsedFolderKey);
    return fileName;
  }
    Future<void> saveLastUsedFile(String fileName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastUsedFileName, fileName);
  }

  /// Get the saved folder path, or null if not set
  Future<String?> getLastUsedFile() async {
    final prefs = await SharedPreferences.getInstance();
    final fileName = prefs.getString(_kLastUsedFileName);
    return fileName;
  }

  static const MethodChannel _channel = MethodChannel('save_file_dialog');

  /// Generate unique filename inside directory by appending (1), (2), etc.
  Future<String> generateUniqueFileName(String directory, String baseName) async {
    final baseFileNameWithoutExt = p.basenameWithoutExtension(baseName);
    final extension = p.extension(baseName);
    int copyIndex = 0;
    String candidate = baseName;
    String filePath = p.dirname(directory);
    while (await File(p.join(directory, "$filePath/$candidate")).exists()) {
      copyIndex++;
      candidate = '$baseFileNameWithoutExt($copyIndex)$extension';
    }
    return candidate;
  }

  /// Shows native save file dialog with last used folder and unique default filename
  Future<String?> showSaveFileDialog(
    String defaultFileName,
    String? initialDirectory, {
    required FileExtensions extension,
  }) async {    
    try {
      final args = <String, dynamic>{
        'defaultFileName': defaultFileName,
      };
      if (initialDirectory != null && initialDirectory.isNotEmpty) {
        args['initialDirectory'] = initialDirectory;
      }
      final path = await _channel.invokeMethod<String>(
        'showSaveFileDialog',
        args,
      );
      return path;
    } on PlatformException catch (e) {
      print('Error showing save file dialog: $e');
      return null;
    }
  }

  /// Saves bytes to file, automatically generates unique filename before dialog
  Future<bool> saveFileWithLastDirAndAutoRename({
    required Uint8List bytes,
    required String baseFileName,
    required String? lastUsedDirectory,
    required FileExtensions extension,
  }) async {
    String uniqueFileName = baseFileName;
    if (lastUsedDirectory != null && lastUsedDirectory.isNotEmpty) {
      uniqueFileName = await generateUniqueFileName(lastUsedDirectory, baseFileName);
    } else {
      uniqueFileName = baseFileName;
    }

    final selectedPath = await showSaveFileDialog(
      uniqueFileName,
      lastUsedDirectory,
      extension: extension,
    );

    if (selectedPath != null && selectedPath.isNotEmpty) {
      try {
        saveLastUsedFolder(selectedPath);
        saveLastUsedFile(uniqueFileName);
        final file = File(selectedPath);
        await file.writeAsBytes(bytes);
        return true;
      } catch (e) {
        print('Failed to save file: $e');
        return false;
      }
    } else {
      print('Save cancelled or no path selected');
      return false;
    }
  }
}
