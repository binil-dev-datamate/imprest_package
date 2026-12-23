import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class AppLogger {
  static late Logger _logger;
  static Level _currentLevel = kReleaseMode ? Level.error : Level.debug;

  static void init({Level? level}) {
    _currentLevel = level ?? _currentLevel;
    _logger = Logger(
      printer: PrettyPrinter(
        methodCount: 0, // No stack trace for non-error logs
        errorMethodCount: 8, // Show 8 methods for errors
        lineLength: 100,
        colors: !kReleaseMode,
        printEmojis: !kReleaseMode,
        printTime: true,
      ),
      level: _currentLevel,
    );
  }

  static Logger get instance => _logger;

  static void setLevel(Level level) {
    _currentLevel = level;
    init(level: level);
  }

  static Level get currentLevel => _currentLevel;
}
