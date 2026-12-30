import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';

/// Prompts for the teacher password. Returns true only when the correct
/// password is entered.
Future<bool> askTeacherPassword(BuildContext context,
    {String reason = 'This action requires the teacher password.'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _PasswordDialog(reason: reason),
  );
  return result ?? false;
}

class _PasswordDialog extends StatefulWidget {
  final String reason;
  const _PasswordDialog({required this.reason});

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();
  String? _error;
  bool _checking = false;
  bool _obscure = true;
  bool? _passwordSet;

  @override
  void initState() {
    super.initState();
    AuthService.isPasswordSet().then((set) {
      if (mounted) setState(() => _passwordSet = set);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // No teacher password has ever been set on this device — let whoever
    // gets here first create one instead of being locked out forever.
    if (_passwordSet == false) {
      if (_controller.text.length < 4) {
        setState(() => _error = 'Password must be at least 4 characters');
        return;
      }
      setState(() {
        _checking = true;
        _error = null;
      });
      await AuthService.setPassword(_controller.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final ok = await AuthService.verifyPassword(_controller.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _checking = false;
        _error = 'Incorrect password';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = _passwordSet == false;
    return AlertDialog(
      title: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: ManaiColors.blue.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.lock_outline, color: ManaiColors.blue),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Teacher Access')),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(creating
              ? 'No teacher password has been set yet. Create one now to '
                  'continue — you\'ll use it for this and future actions.'
              : widget.reason),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            obscureText: _obscure,
            autofocus: true,
            enabled: !_checking,
            decoration: InputDecoration(
              labelText:
                  creating ? 'New password (min 4 characters)' : 'Password',
              errorText: _error,
              prefixIcon: const Icon(Icons.key_outlined),
              suffixIcon: IconButton(
                icon:
                    Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _checking ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (_checking || _passwordSet == null) ? null : _submit,
          child: _checking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.2, color: Colors.white))
              : Text(creating ? 'Set Password' : 'Unlock'),
        ),
      ],
    );
  }
}
