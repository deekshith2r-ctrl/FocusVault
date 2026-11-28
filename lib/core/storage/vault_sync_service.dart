import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_service.dart';

class VaultSyncService {
  static final VaultSyncService instance = VaultSyncService._internal();

  VaultSyncService._internal();

  static const String _prefVaultPathKey = 'focusvault_custom_storage_path';
  static const String _prefPromptedKey = 'focusvault_has_prompted_storage_grant';

  Timer? _debounceTimer;
  bool _isBackingUp = false;

  /// Retrieves the external directory for FocusVault persistent backups.
  /// Priority:
  /// 1. Custom user-granted folder from SharedPreferences.
  /// 2. `/storage/emulated/0/Documents/FocusVault/` (standard public Android Documents directory that survives uninstall).
  /// 3. Fallback to app's external files directory or application documents directory.
  Future<Directory> getExternalVaultDirectory() async {
    final prefs = await SharedPreferences.getInstance();
    final customPath = prefs.getString(_prefVaultPathKey);
    if (customPath != null && customPath.isNotEmpty) {
      final customDir = Directory(customPath);
      if (await customDir.exists()) {
        return customDir;
      }
    }

    // Android public storage path
    if (Platform.isAndroid) {
      final publicDocDir = Directory('/storage/emulated/0/Documents/FocusVault');
      try {
        if (!await publicDocDir.exists()) {
          await publicDocDir.create(recursive: true);
        }
        return publicDocDir;
      } catch (e) {
        debugPrint('Direct /storage/emulated/0/Documents access fallback: $e');
      }
    }

    // Secondary fallback
    try {
      final extDirs = await getExternalStorageDirectories(type: StorageDirectory.documents);
      if (extDirs != null && extDirs.isNotEmpty) {
        final vaultDir = Directory(p.join(extDirs.first.path, 'FocusVault'));
        if (!await vaultDir.exists()) {
          await vaultDir.create(recursive: true);
        }
        return vaultDir;
      }
    } catch (e) {
      debugPrint('getExternalStorageDirectories fallback: $e');
    }

    // Final fallback: internal documents directory
    final appDocs = await getApplicationDocumentsDirectory();
    final fallbackDir = Directory(p.join(appDocs.path, 'FocusVault'));
    if (!await fallbackDir.exists()) {
      await fallbackDir.create(recursive: true);
    }
    return fallbackDir;
  }

  /// Sets a custom user-selected folder (e.g. from FilePicker/SAF).
  Future<void> setCustomVaultPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefVaultPathKey, path);
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    // Immediately sync to the newly selected folder
    await executeAtomicBackup();
  }

  Future<String?> getCustomVaultPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefVaultPathKey);
  }

  Future<bool> hasPromptedStorageGrant() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefPromptedKey) ?? false;
  }

  Future<void> markStorageGrantPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefPromptedKey, true);
  }

  /// Request permissions for uninstall-proof external storage.
  Future<bool> requestStoragePermissions() async {
    if (!Platform.isAndroid) return true;

    var status = await Permission.storage.status;
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }

    if (await Permission.manageExternalStorage.isRestricted ||
        await Permission.manageExternalStorage.isDenied) {
      await Permission.manageExternalStorage.request();
    }

    return status.isGranted || await Permission.manageExternalStorage.isGranted;
  }

  /// Debounced trigger for atomic auto-backup whenever any write/update/delete occurs.
  void scheduleBackup() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      executeAtomicBackup();
    });
  }

  /// Performs atomic serialization of full SQLite state to vault_backup.json and rolling vault_backup_prev.json.
  Future<void> executeAtomicBackup() async {
    if (_isBackingUp) return;
    _isBackingUp = true;

    try {
      final vaultDir = await getExternalVaultDirectory();
      final backupFile = File(p.join(vaultDir.path, 'vault_backup.json'));
      final prevBackupFile = File(p.join(vaultDir.path, 'vault_backup_prev.json'));
      final tempFile = File(p.join(vaultDir.path, 'vault_backup.json.tmp'));

      final fullData = DatabaseService.instance.exportFullDatabaseToJson();
      final jsonString = const JsonEncoder.withIndent('  ').convert(fullData);

      // 1. If vault_backup.json already exists and is non-empty, rotate to vault_backup_prev.json
      if (await backupFile.exists() && (await backupFile.length()) > 0) {
        try {
          await backupFile.copy(prevBackupFile.path);
        } catch (e) {
          debugPrint('Rolling backup copy error: $e');
        }
      }

      // 2. Write new payload atomically via temporary file
      await tempFile.writeAsString(jsonString, flush: true);
      await tempFile.rename(backupFile.path);

      debugPrint('VaultSync: Atomic backup successfully written to ${backupFile.path}');
    } catch (e) {
      debugPrint('VaultSync: Atomic backup error: $e');
    } finally {
      _isBackingUp = false;
    }
  }

  /// Zero-Click Auto-Restore on app startup:
  /// If local SQLite database is empty (fresh install or APK reinstall),
  /// checks for Documents/FocusVault/vault_backup.json and restores all historical records.
  Future<bool> checkAndRestoreIfEmpty() async {
    try {
      final isEmpty = DatabaseService.instance.isDatabaseEmpty();
      if (!isEmpty) {
        debugPrint('VaultSync: Database already contains user data. No auto-restore needed.');
        return false;
      }

      final vaultDir = await getExternalVaultDirectory();
      final backupFile = File(p.join(vaultDir.path, 'vault_backup.json'));
      final prevBackupFile = File(p.join(vaultDir.path, 'vault_backup_prev.json'));

      File? targetFile;
      if (await backupFile.exists() && (await backupFile.length()) > 10) {
        targetFile = backupFile;
      } else if (await prevBackupFile.exists() && (await prevBackupFile.length()) > 10) {
        targetFile = prevBackupFile;
      }

      if (targetFile == null) {
        debugPrint('VaultSync: No previous backup found to auto-restore.');
        return false;
      }

      debugPrint('VaultSync: Zero-Click auto-restoring from ${targetFile.path}...');
      final jsonStr = await targetFile.readAsString();
      final Map<String, dynamic> data = jsonDecode(jsonStr);

      DatabaseService.instance.importFullDatabaseFromJson(data);
      debugPrint('VaultSync: Zero-Click auto-restore complete!');
      return true;
    } catch (e) {
      debugPrint('VaultSync: Error during auto-restore: $e');
      return false;
    }
  }

  /// Manual Export: Saves full backup JSON to a specified file path.
  Future<String> exportManualBackup(String destinationPath) async {
    final fullData = DatabaseService.instance.exportFullDatabaseToJson();
    final jsonString = const JsonEncoder.withIndent('  ').convert(fullData);
    final file = File(destinationPath);
    await file.writeAsString(jsonString, flush: true);
    return file.path;
  }

  /// Manual Import: Reads a specified JSON file and restores all tables.
  Future<bool> importManualBackup(String sourceFilePath) async {
    final file = File(sourceFilePath);
    if (!await file.exists()) {
      throw Exception('Selected backup file does not exist: $sourceFilePath');
    }

    final jsonStr = await file.readAsString();
    final Map<String, dynamic> data = jsonDecode(jsonStr);

    if (!data.containsKey('version')) {
      throw Exception('Invalid backup format: missing version header.');
    }

    DatabaseService.instance.importFullDatabaseFromJson(data);
    // Trigger sync to external persistent vault
    await executeAtomicBackup();
    return true;
  }
}
