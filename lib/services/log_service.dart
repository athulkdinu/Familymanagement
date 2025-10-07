import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

// Helper class for building log messages
class StringBuilder {
  final StringBuffer _buffer = StringBuffer();

  void write(Object? obj) {
    _buffer.write(obj);
  }

  void writeln([Object? obj = '']) {
    _buffer.writeln(obj);
  }

  @override
  String toString() {
    return _buffer.toString();
  }
}

class LogService {
  static final LogService _instance = LogService._internal();
  static const String _logPathKey = 'log_file_path';
  String? _logFilePath;
  final DateFormat _dateFormatter = DateFormat('yyyy-MM-dd HH:mm:ss');

  factory LogService() {
    return _instance;
  }

  LogService._internal() {
    _loadLogPath();
  }

  // Load the saved log file path from SharedPreferences
  Future<void> _loadLogPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _logFilePath = prefs.getString(_logPathKey);

      // If no path is set, use default path in application directory
      if (_logFilePath == null) {
        final appDir = await getApplicationDocumentsDirectory();
        _logFilePath = '${appDir.path}/family_manager_log.txt';
        await setLogFilePath(_logFilePath!);
      }

      if (kDebugMode) developer.log('Log file path loaded: $_logFilePath', name: 'LogService');
    } catch (e) {
      if (kDebugMode) developer.log('Error loading log file path: $e', name: 'LogService');
    }
  }

  // Get the current log file path
  Future<String?> getLogFilePath() async {
    if (_logFilePath == null) {
      await _loadLogPath();
    }
    return _logFilePath;
  }

  // Set a new log file path and save it to SharedPreferences
  Future<bool> setLogFilePath(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_logPathKey, path);
      _logFilePath = path;

      // Create or validate log file
      final file = File(path);
      if (!file.existsSync()) {
        // Create file with initial header
        await file.create(recursive: true);
        await file.writeAsString(
          '===== Family Manager Log Started at ${_dateFormatter.format(DateTime.now())} =====\n\n',
        );
      }

      return true;
    } catch (e) {
      if (kDebugMode) developer.log('Error setting log file path: $e', name: 'LogService');
      return false;
    }
  }

  // Log a message to the configured file
  Future<bool> log(String message,
      {String name = 'App', Object? error, StackTrace? stackTrace}) async {
    try {
      // Check if log path is set
      if (_logFilePath == null) {
        await _loadLogPath();
        if (_logFilePath == null) {
          if (kDebugMode) developer.log('Cannot log to file: No log file configured', name: 'LogService');
          return false;
        }
      }

      final file = File(_logFilePath!);
      final timestamp = _dateFormatter.format(DateTime.now());
      final logMessage = StringBuilder();

      logMessage.writeln('[$timestamp] [$name] $message');

      if (error != null) {
        logMessage.writeln('ERROR: $error');
      }

      if (stackTrace != null) {
        logMessage.writeln('STACK TRACE: $stackTrace');
      }

      logMessage.writeln('-' * 80);

      // Append to the file
      await file.writeAsString(
        logMessage.toString(),
        mode: FileMode.append,
      );

      // Also log to developer console
      developer.log(message, name: name, error: error, stackTrace: stackTrace);

      return true;
    } catch (e) {
      if (kDebugMode) developer.log('Error writing to log file: $e', name: 'LogService');
      return false;
    }
  }
}
