import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../db/database_helper.dart';
import '../services/excel_service.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../widgets/module_intro.dart';
import '../widgets/password_dialog.dart';

enum _DatePreset { today, thisWeek, thisMonth, custom }

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  late DateTime _from;
  late DateTime _to;
  _DatePreset _preset = _DatePreset.today;
  bool _busy = false;
  String? _lastExportPath;

  final _fmt = DateFormat('yyyy-MM-dd');
  final _displayFmt = DateFormat('MMM d, y');

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _from = _today;
    _to = _today;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'export',
        icon: Icons.file_download_outlined,
        color: ManaiColors.gold,
        title: 'Export Attendance',
        message: 'Turn attendance records into an Excel file you can save '
            'or send — for example over USB or Bluetooth.',
        tips: const [
          'Pick a quick range — Today, This Week, or This Month.',
          'Need something else? Choose "Custom" to pick exact dates.',
          'You\'ll be asked for the teacher password before exporting.',
          'The file is saved on this device, then a share sheet opens automatically.',
        ],
      );

  void _applyPreset(_DatePreset preset) {
    setState(() {
      _preset = preset;
      switch (preset) {
        case _DatePreset.today:
          _from = _today;
          _to = _today;
        case _DatePreset.thisWeek:
          _from = _today.subtract(Duration(days: _today.weekday - 1));
          _to = _today;
        case _DatePreset.thisMonth:
          _from = DateTime(_today.year, _today.month, 1);
          _to = _today;
        case _DatePreset.custom:
          break;
      }
    });
  }

  Future<void> _pickDate(bool isFrom) async {
    final initial = isFrom ? _from : _to;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = picked;
        if (_from.isAfter(_to)) _from = _to;
      }
    });
  }

  Future<void> _export() async {
    if (!await askTeacherPassword(context,
        reason: 'Exporting attendance requires the teacher password.')) {
      return;
    }
    setState(() => _busy = true);
    try {
      final teacher = await TeacherService.getProfile();
      final entries = await DatabaseHelper.instance.entries(
        fromDate: _fmt.format(_from),
        toDate: _fmt.format(_to),
      );
      if (entries.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content:
                  Text('No attendance records in the selected range.')));
        }
        return;
      }
      final file = await ExcelService.exportAttendance(
        entries: entries,
        fromDate: _fmt.format(_from),
        toDate: _fmt.format(_to),
        teacher: teacher,
      );
      if (!mounted) return;
      setState(() => _lastExportPath = file.path);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        subject: 'Man-ai Attendance Report',
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _presetChip(String label, _DatePreset preset) {
    final selected = _preset == preset;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? Colors.white : ManaiColors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 13.5,
      ),
      backgroundColor: Colors.white,
      selectedColor: ManaiColors.blue,
      side: BorderSide(color: selected ? ManaiColors.blue : ManaiColors.border),
      shape: const StadiumBorder(),
      onSelected: (_) => _applyPreset(preset),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Export Attendance')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date range',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick a quick range, or choose Custom for specific dates.',
                    style: TextStyle(color: ManaiColors.inkMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _presetChip('Today', _DatePreset.today),
                      _presetChip('This Week', _DatePreset.thisWeek),
                      _presetChip('This Month', _DatePreset.thisMonth),
                      _presetChip('Custom', _DatePreset.custom),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_preset == _DatePreset.custom)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text('From\n${_displayFmt.format(_from)}',
                                textAlign: TextAlign.center),
                            onPressed: () => _pickDate(true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text('To\n${_displayFmt.format(_to)}',
                                textAlign: TextAlign.center),
                            onPressed: () => _pickDate(false),
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: ManaiColors.blue.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ManaiColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event,
                              color: ManaiColors.blue, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _from == _to
                                  ? _displayFmt.format(_from)
                                  : '${_displayFmt.format(_from)} – ${_displayFmt.format(_to)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.file_download),
            label: Text(_busy ? 'Exporting…' : 'Export to Excel (.xlsx)'),
          ),
          const SizedBox(height: 10),
          const Text(
            'The teacher password is required. The report is saved on this '
            'device and can be shared (USB, Bluetooth, etc.) — no internet '
            'needed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: ManaiColors.inkMuted),
          ),
          if (_lastExportPath != null) ...[
            const SizedBox(height: 12),
            Card(
              color: ManaiColors.laurel.withValues(alpha: 0.08),
              child: ListTile(
                leading:
                    const Icon(Icons.check_circle, color: ManaiColors.laurel),
                title: const Text('Export complete'),
                subtitle: Text('Saved as ${p.basename(_lastExportPath!)}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
