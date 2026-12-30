import 'package:flutter/material.dart';

import '../services/onboarding_service.dart';

/// A short "how this screen works" walkthrough shown the first time a
/// teacher opens a given module. Shows once automatically (tracked by
/// [moduleKey] in [OnboardingService]); the "Don't show this again" switch
/// lets the teacher choose to keep seeing it, and Settings can bring every
/// intro back with [OnboardingService.resetAll].
class ModuleIntro {
  ModuleIntro._();

  /// Shows the intro for [moduleKey] if it hasn't been seen yet. Safe to
  /// call from `initState` via a post-frame callback.
  static Future<void> maybeShow(
    BuildContext context, {
    required String moduleKey,
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    List<String> tips = const [],
  }) async {
    if (await OnboardingService.hasSeen(moduleKey)) return;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ModuleIntroDialog(
        moduleKey: moduleKey,
        icon: icon,
        color: color,
        title: title,
        message: message,
        tips: tips,
      ),
    );
  }
}

class _ModuleIntroDialog extends StatefulWidget {
  final String moduleKey;
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final List<String> tips;

  const _ModuleIntroDialog({
    required this.moduleKey,
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.tips,
  });

  @override
  State<_ModuleIntroDialog> createState() => _ModuleIntroDialogState();
}

class _ModuleIntroDialogState extends State<_ModuleIntroDialog> {
  bool _dontShowAgain = true;

  Future<void> _dismiss() async {
    if (_dontShowAgain) {
      await OnboardingService.markSeen(widget.moduleKey);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(widget.icon, color: widget.color, size: 32),
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(widget.message,
                style: Theme.of(context).textTheme.bodyMedium),
            if (widget.tips.isNotEmpty) ...[
              const SizedBox(height: 16),
              for (final tip in widget.tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle, size: 18, color: widget.color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(tip,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 4),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Checkbox(
                      value: _dontShowAgain,
                      onChanged: (v) =>
                          setState(() => _dontShowAgain = v ?? true),
                    ),
                    const Expanded(
                      child: Text("Don't show this again",
                          style: TextStyle(fontSize: 13.5)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _dismiss,
            style: FilledButton.styleFrom(backgroundColor: widget.color),
            child: const Text('Got it'),
          ),
        ),
      ],
    );
  }
}
