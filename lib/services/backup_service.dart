import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';

/// Thrown when a picked file isn't a valid Man-ai Attendance backup.
class InvalidBackupException implements Exception {
  final String message;
  const InvalidBackupException(this.message);
  @override
  String toString() => message;
}

/// Full-data backup/restore. This app is fully offline with no server, so
/// "recovering data after an uninstall" means the teacher saves a backup
/// file themselves (Drive, USB, email, etc.) and restores from it later —
/// there is nothing automatic about it.
///
/// A backup is a single .zip containing the raw SQLite database (every
/// student and attendance record) plus every local preference (teacher
/// profile, operation hours, password hash, onboarding flags) so a restore
/// needs zero re-entry.
class BackupService {
  BackupService._();

  static const _appId = 'manai_attendance';
  static const _manifestEntry = 'manifest.json';
  static const _dbEntry = 'database.db';
  static const _prefsEntry = 'prefs.json';

  /// Builds a backup zip in the app's documents folder and returns it.
  static Future<File> createBackup() async {
    // Close the connection first so every write is flushed to the actual
    // .db file before we copy its bytes.
    await DatabaseHelper.instance.close();
    final dbBytes =
        await File(await DatabaseHelper.instance.databasePath).readAsBytes();

    final prefs = await SharedPreferences.getInstance();
    final prefsJson = jsonEncode({
      for (final key in prefs.getKeys()) key: prefs.get(key),
    });

    final manifestJson = jsonEncode({
      'app': _appId,
      'createdAt': DateTime.now().toIso8601String(),
    });

    final archive = Archive()
      ..addFile(_entry(_manifestEntry, manifestJson))
      ..addFile(ArchiveFile(_dbEntry, dbBytes.length, dbBytes))
      ..addFile(_entry(_prefsEntry, prefsJson));

    final zipBytes = ZipEncoder().encode(archive)!;
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final file =
        File('${dir.path}${Platform.pathSeparator}manai_backup_$stamp.zip');
    await file.writeAsBytes(zipBytes, flush: true);
    return file;
  }

  static ArchiveFile _entry(String name, String jsonText) {
    final bytes = utf8.encode(jsonText);
    return ArchiveFile(name, bytes.length, bytes);
  }

  /// Builds a backup and opens the share sheet so the teacher can save it
  /// somewhere that survives an uninstall.
  static Future<File> shareBackup() async {
    final file = await createBackup();
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      subject: 'Man-ai Attendance Backup',
    ));
    return file;
  }

  static Future<Archive> _readArchive(String backupPath) async {
    final bytes = await File(backupPath).readAsBytes();
    return ZipDecoder().decodeBytes(bytes);
  }

  /// Replaces the current database and every local preference with the
  /// contents of the backup at [backupPath]. Irreversible — the caller
  /// must confirm with the teacher before calling this.
  static Future<void> restoreBackup(String backupPath) async {
    final archive = await _readArchive(backupPath);

    final manifestFile = archive.findFile(_manifestEntry);
    Object? manifest;
    if (manifestFile != null) {
      manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>));
    }
    if (manifest is! Map || manifest['app'] != _appId) {
      throw const InvalidBackupException(
          "This doesn't look like a Man-ai Attendance backup file.");
    }

    final dbFile = archive.findFile(_dbEntry);
    final prefsFile = archive.findFile(_prefsEntry);
    if (dbFile == null || prefsFile == null) {
      throw const InvalidBackupException(
          'Backup file is incomplete or corrupted.');
    }

    await DatabaseHelper.instance.close();
    final dbPath = await DatabaseHelper.instance.databasePath;
    await File(dbPath).writeAsBytes(dbFile.content as List<int>, flush: true);

    final prefsMap =
        jsonDecode(utf8.decode(prefsFile.content as List<int>)) as Map;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    for (final entry in prefsMap.entries) {
      final key = entry.key as String;
      final value = entry.value;
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      } else if (value is List) {
        await prefs.setStringList(key, value.map((e) => '$e').toList());
      }
    }
  }
}
