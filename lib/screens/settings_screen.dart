import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/onboarding_service.dart';
import '../theme.dart';
import '../widgets/backup_actions.dart';
import '../widgets/module_intro.dart';
import '../widgets/password_dialog.dart';
import '../widgets/school_logo.dart';
import 'teacher_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'settings',
        icon: Icons.settings_outlined,
        color: ManaiColors.blue,
        title: 'Settings',
        message: 'Manage the teacher password, your class details, and '
            'app tutorials from here.',
        tips: const [
          'The teacher password protects exports, imports, and settings.',
          'Update your name, grade/section, or school hours under "Teacher profile".',
          'Create a backup regularly — it\'s the only way to recover your data if the app is ever uninstalled.',
          'Forgot how a screen works? Replay its tutorial any time below.',
        ],
      );

  Future<void> _editTeacherProfile(BuildContext context) async {
    if (!await askTeacherPassword(context,
        reason: 'Editing the teacher profile requires the teacher password.')) {
      return;
    }
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TeacherProfileScreen()));
  }

  Future<void> _replayTutorials(BuildContext context) async {
    await OnboardingService.resetAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Tutorials reset — they\'ll pop up again as you visit each screen.')));
  }

  Future<void> _changePassword(BuildContext context) async {
    if (!await askTeacherPassword(context,
        reason: 'Enter the current teacher password.')) {
      return;
    }
    if (!context.mounted) return;
    final controller = TextEditingController();
    final newPassword = await showDialog<String>(
      context: context,
      builder: (context) => _NewPasswordDialog(controller: controller),
    );
    if (newPassword != null && newPassword.length >= 4) {
      await AuthService.setPassword(newPassword);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Password updated.')));
      }
    } else if (newPassword != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password must be at least 4 characters.'),
          backgroundColor: ManaiColors.flameRed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: SchoolLogo(size: 110)),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Man-ai Elementary School',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: ManaiColors.blue, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Southwest District · Man-ai, Tignapoloan\nCagayan de Oro City · Est. 1993',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: ManaiColors.inkMuted),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.badge_outlined, color: ManaiColors.blue),
              title: const Text('Teacher profile'),
              subtitle: const Text(
                  'Name, assigned grade/section, and operation hours'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _editTeacherProfile(context),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.password, color: ManaiColors.blue),
              title: const Text('Change teacher password'),
              subtitle: const Text('Protects exports, imports, and settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _changePassword(context),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.school_outlined, color: ManaiColors.blue),
              title: const Text('Show tutorials again'),
              subtitle:
                  const Text('Bring back the first-time tips on every screen'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _replayTutorials(context),
            ),
          ),
          const SizedBox(height: 24),
          Text('Backup & Restore',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text(
            'This app is fully offline — if it\'s ever uninstalled, all '
            'data goes with it unless you\'ve saved a backup somewhere '
            'safe (Drive, USB, email).',
            style: TextStyle(color: ManaiColors.inkMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.backup_outlined, color: ManaiColors.blue),
              title: const Text('Create backup'),
              subtitle: const Text(
                  'Save students, attendance, and settings to a file'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => runCreateBackup(context),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_backup_restore,
                  color: ManaiColors.flameRed),
              title: const Text('Restore backup'),
              subtitle: const Text(
                  'Replace all data on this device from a backup file'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => runRestoreBackup(context),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('Man-ai Attendance v1.0 — works fully offline. '
                      'All data is stored on this device only.\n\n'
                      '• Scan QR: time in on first scan, time out on second, '
                      'flagged Late/Early Out against operation hours\n'
                      '• Manual Attendance: for lost or forgotten QR cards\n'
                      '• Present today: tap the home screen tile to see '
                      "who's timed in/out today\n"
                      '• Students: add, edit, import from Excel, print QR cards\n'
                      '• Export: Excel report by date range (password required)\n'
                      '• Backup: save everything to a file; restore it after a '
                      'reinstall to recover your data'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewPasswordDialog extends StatefulWidget {
  final TextEditingController controller;
  const _NewPasswordDialog({required this.controller});

  @override
  State<_NewPasswordDialog> createState() => _NewPasswordDialogState();
}

class _NewPasswordDialogState extends State<_NewPasswordDialog> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Password'),
      content: TextField(
        controller: widget.controller,
        obscureText: _obscure,
        autofocus: true,
        onSubmitted: (v) => Navigator.pop(context, v),
        decoration: InputDecoration(
          labelText: 'New teacher password',
          helperText: 'At least 4 characters',
          suffixIcon: IconButton(
            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(context, widget.controller.text),
            child: const Text('Save')),
      ],
    );
  }
}
