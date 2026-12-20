import 'i_file_saver.dart';

import 'web_file_saver.dart' if (dart.library.io) 'windows_file_saver.dart' as platform;

/// A factory that creates platform-specific FileSaver implementations
class FileSaverFactory {
  /// Creates a platform-specific implementation of IFileSaver
  static IFileSaver createFileSaver() {
    return platform.createPlatformFileSaver();
  }
}
