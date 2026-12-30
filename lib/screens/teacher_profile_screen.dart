import 'package:flutter/material.dart';

import '../models/teacher.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../utils/time_format.dart';
import '../widgets/school_logo.dart';
import 'home_screen.dart';

/// Teacher profile: name, the one grade/section this device's roster
/// belongs to, and the school's daily operation hours (used to flag late
/// time-ins / early time-outs). Used both for first-run setup and for
/// editing later from Settings.
class TeacherProfileScreen extends StatefulWidget {
  final bool setup;
  const TeacherProfileScreen({super.key, this.setup = false});

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _middle = TextEditingController();
  final _last = TextEditingController();
  final _suffix = TextEditingController();
  final _grade = TextEditingController();
  final _section = TextEditingController();
  TimeOfDay _start = const TimeOfDay(hour: 7, minute: 30);
  TimeOfDay _end = const TimeOfDay(hour: 16, minute: 30);
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await TeacherService.getProfile();
    if (!mounted) return;
    setState(() {
      _first.text = t.firstName;
      _middle.text = t.middleName;
      _last.text = t.lastName;
      _suffix.text = t.suffix;
      _grade.text = t.grade;
      _section.text = t.section;
      _start = _parseTod(t.operationStart);
      _end = _parseTod(t.operationEnd);
      _loading = false;
    });
  }

  static TimeOfDay _parseTod(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  static String _formatTod(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    for (final c in [_first, _middle, _last, _suffix, _grade, _section]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final teacher = Teacher(
      firstName: _first.text.trim(),
      middleName: _middle.text.trim(),
      lastName: _last.text.trim(),
      suffix: _suffix.text.trim(),
      grade: _grade.text.trim(),
      section: _section.text.trim(),
      operationStart: _formatTod(_start),
      operationEnd: _formatTod(_end),
    );
    await TeacherService.saveProfile(teacher);
    if (!mounted) return;
    if (widget.setup) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? 'Required' : null;

    final form = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.setup) ...[
            const Center(child: SchoolLogo(size: 100)),
            const SizedBox(height: 12),
            Text(
              'Teacher Profile Setup',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: ManaiColors.blue, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'This one-time setup assigns the grade/section for the whole '
              'student roster on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ManaiColors.inkMuted),
            ),
            const SizedBox(height: 20),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ManaiColors.blue.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: ManaiColors.blue),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This app is single-class — changing the grade/section '
                      'here updates every student on the roster.',
                      style: TextStyle(fontSize: 13, color: ManaiColors.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          Text('Teacher name', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextFormField(
              controller: _last,
              decoration: const InputDecoration(labelText: 'Last name'),
              validator: required),
          const SizedBox(height: 8),
          TextFormField(
              controller: _first,
              decoration: const InputDecoration(labelText: 'First name'),
              validator: required),
          const SizedBox(height: 8),
          TextFormField(
              controller: _middle,
              decoration:
                  const InputDecoration(labelText: 'Middle name (optional)')),
          const SizedBox(height: 8),
          TextFormField(
              controller: _suffix,
              decoration: const InputDecoration(
                  labelText: 'Suffix (optional, e.g. Jr., III)')),
          const SizedBox(height: 20),
          Text('Class assignment', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextFormField(
                  controller: _grade,
                  decoration: const InputDecoration(
                      labelText: 'Grade',
                      prefixIcon: Icon(Icons.class_outlined)),
                  validator: required),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                  controller: _section,
                  decoration: const InputDecoration(
                      labelText: 'Section',
                      prefixIcon: Icon(Icons.groups_outlined)),
                  validator: required),
            ),
          ]),
          const SizedBox(height: 20),
          Text('Operation hours', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text(
            'Used to flag students who time in late or time out early.',
            style: TextStyle(fontSize: 12.5, color: ManaiColors.inkMuted),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.login, size: 18),
                label: Text('Starts: ${formatTime12h(_formatTod(_start))}'),
                onPressed: () => _pickTime(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout, size: 18),
                label: Text('Ends: ${formatTime12h(_formatTod(_end))}'),
                onPressed: () => _pickTime(false),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(widget.setup ? 'Save & Continue' : 'Save'),
          ),
        ],
      ),
    );

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (widget.setup) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: form,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [form],
      ),
    );
  }
}
