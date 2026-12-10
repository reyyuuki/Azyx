import 'dart:async';
import 'dart:collection';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

enum AzyxLogLevel { debug, info, warning, error }

class AzyxLogEntry {
  final DateTime timestamp;
  final AzyxLogLevel level;
  final String tag;
  final String message;
  final Object? error;
  final StackTrace? stackTrace;
  final int sequenceId;

  const AzyxLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
    required this.sequenceId,
    this.error,
    this.stackTrace,
  });

  String get formattedTimestamp {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    final ms = timestamp.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  String get levelPrefix => switch (level) {
        AzyxLogLevel.debug => 'DEBUG',
        AzyxLogLevel.info => 'INFO',
        AzyxLogLevel.warning => 'WARN',
        AzyxLogLevel.error => 'ERROR',
      };

  String toFormattedString() {
    final buffer = StringBuffer(
      '[$formattedTimestamp][$levelPrefix][$tag] $message',
    );
    if (error != null) {
      buffer.write('\nERROR: $error');
    }
    if (stackTrace != null) {
      buffer.write('\nSTACK: $stackTrace');
    }
    return buffer.toString();
  }
}

class AzyxLogger {
  static const String _enabledKey = 'logger_enabled';
  static const String _dirKey = 'logger_custom_dir';
  static const int maxMemoryLogs = 1000;
  static const int _maxLogFileSizeBytes = 1024 * 1024;

  static File? _logFile;
  static IOSink? _fileSink;
  static bool _isInitialized = false;
  static bool _isEnabled = false;
  static String? _customDir;
  static int _sequenceCounter = 0;

  static final ListQueue<AzyxLogEntry> _memoryLogs = ListQueue<AzyxLogEntry>();
  static final StreamController<AzyxLogEntry> _liveStreamController =
      StreamController<AzyxLogEntry>.broadcast();
  static final StreamController<void> _clearStreamController =
      StreamController<void>.broadcast();
  static final List<String> _pendingFileLogs = <String>[];
  static Timer? _flushTimer;

  static Stream<AzyxLogEntry> get liveStream => _liveStreamController.stream;
  static Stream<void> get onClear => _clearStreamController.stream;
  static List<AzyxLogEntry> get recentLogs =>
      _memoryLogs.toList(growable: false);
  static bool get isEnabled => _isEnabled;
  static bool get isInitialized => _isInitialized;
  static String? get customDirectory => _customDir;
  static File? get logFile => _logFile;

  static Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;
    try {
      if (Hive.isBoxOpen('offline-data')) {
        final box = Hive.box('offline-data');
        _isEnabled = box.get(_enabledKey, defaultValue: false) == true;
        final savedDir = box.get(_dirKey)?.toString().trim();
        _customDir =
            (savedDir != null && savedDir.isNotEmpty) ? savedDir : null;
      }
      if (_isEnabled) {
        await _ensureLogFileReady();
        _record(
          AzyxLogLevel.info,
          'LOGGER',
          'AzyX Logger initialized (${Platform.operatingSystem})',
        );
      }
    } catch (e) {
      developer.log('AzyxLogger init error: $e');
    }
  }

  static Future<String> getResolvedLogDirectory() async {
    if (_customDir != null && _customDir!.isNotEmpty) {
      return _customDir!;
    }
    final docs = await getApplicationDocumentsDirectory();
    return '${docs.path}${Platform.pathSeparator}AzyX${Platform.pathSeparator}logs';
  }

  static Future<void> setEnabled(bool enabled) async {
    _isEnabled = enabled;
    if (Hive.isBoxOpen('offline-data')) {
      Hive.box('offline-data').put(_enabledKey, enabled);
    }
    if (enabled) {
      await _ensureLogFileReady();
      _record(
        AzyxLogLevel.info,
        'LOGGER',
        'Logging enabled (${Platform.operatingSystem})',
      );
    } else {
      await flush();
      try {
        await _fileSink?.close();
      } catch (_) {}
      _fileSink = null;
    }
  }

  static Future<void> setCustomDirectory(String? dirPath) async {
    final trimmed = dirPath?.trim();
    _customDir = (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
    if (Hive.isBoxOpen('offline-data')) {
      if (_customDir == null) {
        Hive.box('offline-data').delete(_dirKey);
      } else {
        Hive.box('offline-data').put(_dirKey, _customDir);
      }
    }
    if (_isEnabled) {
      await flush();
      try {
        await _fileSink?.close();
      } catch (_) {}
      _fileSink = null;
      await _ensureLogFileReady();
    }
  }

  static Future<void> _ensureLogFileReady() async {
    if (_fileSink != null && _logFile != null) return;
    try {
      final dirPath = await getResolvedLogDirectory();
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('$dirPath${Platform.pathSeparator}azyx_logs.txt');
      if (await file.exists()) {
        final size = await file.length();
        if (size >= _maxLogFileSizeBytes) {
          final backup = File(
            '$dirPath${Platform.pathSeparator}azyx_logs.prev.txt',
          );
          if (await backup.exists()) {
            await backup.delete();
          }
          await file.rename(backup.path);
        }
      }
      _logFile = File('$dirPath${Platform.pathSeparator}azyx_logs.txt');
      _fileSink = _logFile!.openWrite(mode: FileMode.append);
    } catch (e) {
      developer.log('Failed to prepare log file: $e');
    }
  }

  static void d(String message, {String tag = 'APP'}) {
    if (!_isEnabled) return;
    _record(AzyxLogLevel.debug, tag, message);
  }

  static void i(String message, {String tag = 'APP'}) {
    if (!_isEnabled) return;
    _record(AzyxLogLevel.info, tag, message);
  }

  static void w(String message, {String tag = 'APP', Object? error}) {
    if (!_isEnabled) return;
    _record(AzyxLogLevel.warning, tag, message, error: error);
  }

  static void e(
    String message, {
    String tag = 'ERROR',
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!_isEnabled) return;
    _record(
      AzyxLogLevel.error,
      tag,
      message,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void _record(
    AzyxLogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final entry = AzyxLogEntry(
      timestamp: DateTime.now(),
      level: level,
      tag: tag,
      message: message,
      sequenceId: ++_sequenceCounter,
      error: error,
      stackTrace: stackTrace,
    );

    if (_memoryLogs.length >= maxMemoryLogs) {
      _memoryLogs.removeFirst();
    }
    _memoryLogs.addLast(entry);
    if (!_liveStreamController.isClosed) {
      _liveStreamController.add(entry);
    }

    _pendingFileLogs.add(entry.toFormattedString());
    _scheduleFlush();
  }

  static void _scheduleFlush() {
    _flushTimer ??= Timer(const Duration(milliseconds: 350), () {
      _flushTimer = null;
      flush();
    });
  }

  static Future<void> flush() async {
    if (_pendingFileLogs.isEmpty || _fileSink == null) return;
    final lines = List<String>.from(_pendingFileLogs);
    _pendingFileLogs.clear();
    try {
      for (final line in lines) {
        _fileSink!.writeln(line);
      }
      await _fileSink!.flush();
    } catch (_) {}
  }

  static Future<String> buildExportText() async {
    await flush();
    final buffer = StringBuffer();
    buffer.writeln('=== AzyX Diagnostic Logs ===');
    buffer.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}');
    buffer.writeln('============================');
    if (_logFile != null && await _logFile!.exists()) {
      try {
        final content = await _logFile!.readAsString();
        if (content.trim().isNotEmpty) {
          buffer.write(content);
          return buffer.toString();
        }
      } catch (_) {}
    }
    for (final entry in _memoryLogs) {
      buffer.writeln(entry.toFormattedString());
    }
    return buffer.toString();
  }

  static Future<void> copyAllLogs() async {
    final text = await buildExportText();
    await Clipboard.setData(ClipboardData(text: text));
    azyxSnackBar('Logs copied to clipboard');
  }

  static Future<void> exportLogs() async {
    final text = await buildExportText();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName = 'azyx_logs_$stamp.txt';
    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        final savePath = await FilePicker.platform.saveFile(
          dialogTitle: 'Export AzyX Logs',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const ['txt', 'log'],
        );
        if (savePath != null && savePath.trim().isNotEmpty) {
          await File(savePath).writeAsString(text);
          azyxSnackBar('Logs exported to $savePath');
          return;
        }
      }
      final dirPath = await getResolvedLogDirectory();
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final outFile = File('$dirPath${Platform.pathSeparator}$fileName');
      await outFile.writeAsString(text);
      await Clipboard.setData(ClipboardData(text: text));
      azyxSnackBar('Logs saved & copied to clipboard');
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: text));
      azyxSnackBar('Logs copied to clipboard');
    }
  }

  static Future<void> clearLogs() async {
    _memoryLogs.clear();
    _pendingFileLogs.clear();
    try {
      await _fileSink?.flush();
      await _fileSink?.close();
      _fileSink = null;
      if (_logFile != null && await _logFile!.exists()) {
        await _logFile!.writeAsString('');
      }
      if (_isEnabled) {
        await _ensureLogFileReady();
      }
    } catch (_) {}
    if (!_clearStreamController.isClosed) {
      _clearStreamController.add(null);
    }
  }
}
