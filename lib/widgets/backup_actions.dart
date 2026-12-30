import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import '../services/backup_service.dart';
import '../theme.dart';
import 'password_dialog.dart';

/// Creates a backup and opens the share sheet so the teacher can save it
/// somewhere that survives an uninstall (Drive, USB, email, etc.).
Future<void> runCreateBackup(BuildContext context,
    {bool requirePassword = true}) async {
  if (requirePassword &&
      !await askTeacherPassword(context,
          reason: 'Creating a backup requires the teacher password.')) {
    return;
  }
  if (!context.mounted) return;
  try {
    final file = await BackupService.shareBackup();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Backup created: ${file.uri.pathSegments.last}'),
      backgroundColor: ManaiColors.laurel,
    ));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Could not create backup: $e'),
      backgroundColor: ManaiColors.flameRed,
    ));
  }
}

/// Picks a backup file, confirms with the teacher, restores it, then
/// reloads the app from a fresh Home screen. Set [requirePassword] to
/// false for the first-run "already have a backup?" path, where no
/// password exists yet on this device.
Future<void> runRestoreBackup(BuildContext context,
    {bool requirePassword = true}) async {
  if (requirePassword &&
      !await askTeacherPassword(context,
          reason: 'Restoring a backup requires the teacher password.')) {
    return;
  }
  if (!context.mounted) return;

  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['zip'],
  );
  final path = picked?.files.firstOrNull?.path;
  if (path == null) return;
  if (!context.mounted) return;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restore this backup?'),
      content: const Text(
          'This replaces ALL current data on this device — students, '
          'attendance history, password, and settings — with the '
          "backup's contents. This cannot be undone."),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: ManaiColors.flameRed),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Restore'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  if (!context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        const Center(child: CircularProgressIndicator(color: Colors.white)),
  );
  try {
    await BackupService.restoreBackup(path);
    if (!context.mounted) return;
    // Clears the whole navigation stack (including the loading dialog)
    // and rebuilds from a fresh Home screen so every screen picks up the
    // restored data instead of stale in-memory state.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  } catch (e) {
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Could not restore backup: $e'),
      backgroundColor: ManaiColors.flameRed,
    ));
  }
}
