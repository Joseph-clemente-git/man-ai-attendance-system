import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/student.dart';
import '../models/teacher.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../utils/time_format.dart';
import '../widgets/module_intro.dart';

/// Fallback when a student's QR card is lost or forgotten: search by name
/// or LRN and record time in / time out with one tap.
class ManualAttendanceScreen extends StatefulWidget {
  const ManualAttendanceScreen({super.key});

  @override
  State<ManualAttendanceScreen> createState() =>
      _ManualAttendanceScreenState();
}

class _ManualAttendanceScreenState extends State<ManualAttendanceScreen> {
  final _searchController = TextEditingController();
  List<Student> _students = [];
  Map<int, AttendanceRecord> _todayRecords = {};
  Teacher _teacher = const Teacher();

  String get _today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'manual_attendance',
        icon: Icons.fact_check_outlined,
        color: ManaiColors.flameRed,
        title: 'Manual Attendance',
        message: 'Use this when a student\'s QR card is lost or forgotten '
            '— no scanning needed.',
        tips: const [
          'Search by typing the student\'s name or LRN.',
          'Tap the colored button on a student\'s row to record Time In, then Time Out.',
          'Made a mistake? Tap the small undo icon next to a marked student to remove it.',
        ],
      );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    final teacher = await TeacherService.getProfile();
    final students = await db.students(search: _searchController.text);

    final records = <int, AttendanceRecord>{};
    for (final s in students) {
      final r = await db.recordFor(s.id!, _today);
      if (r != null) records[s.id!] = r;
    }

    if (!mounted) return;
    setState(() {
      _teacher = teacher;
      _students = students;
      _todayRecords = records;
    });
  }

  Future<void> _mark(Student student) async {
    final now = DateTime.now();
    final time = DateFormat('HH:mm:ss').format(now);
    final display = formatTime12h(time);
    final existing = _todayRecords[student.id!];

    if (existing == null) {
      await DatabaseHelper.instance.insertRecord(AttendanceRecord(
        studentId: student.id!,
        date: _today,
        timeIn: time,
        method: 'manual',
      ));
      final late = _teacher.isLateTimeIn(time) ? ' (Late)' : '';
      _toast('${student.fullName} — TIME IN $display$late', ManaiColors.laurel);
    } else if (existing.timeOut == null) {
      await DatabaseHelper.instance.updateRecord(AttendanceRecord(
        id: existing.id,
        studentId: existing.studentId,
        date: existing.date,
        timeIn: existing.timeIn,
        timeOut: time,
        method: existing.method,
      ));
      final early = _teacher.isEarlyTimeOut(time) ? ' (Early Out)' : '';
      _toast('${student.fullName} — TIME OUT $display$early', ManaiColors.blue);
    } else {
      _toast('${student.fullName} already completed today', Colors.grey);
    }
    await _load();
  }

  Future<void> _undo(Student student) async {
    final existing = _todayRecords[student.id!];
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove attendance?'),
        content: Text(
            "Delete today's attendance record for ${student.fullName}?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteRecord(existing.id!);
      await _load();
    }
  }

  void _toast(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manual Attendance')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search name or LRN…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: _students.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off,
                              size: 56,
                              color: ManaiColors.inkMuted.withValues(alpha: 0.6)),
                          const SizedBox(height: 12),
                          const Text('No students found.',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          const Text('Add or import students first.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: ManaiColors.inkMuted)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    itemCount: _students.length,
                    itemBuilder: (context, i) {
                      final s = _students[i];
                      final r = _todayRecords[s.id!];
                      final (label, color) = switch (r) {
                        null => ('Time In', ManaiColors.laurel),
                        AttendanceRecord(timeOut: null) => (
                            'Time Out',
                            ManaiColors.blue
                          ),
                        _ => ('Done', Colors.grey),
                      };
                      final inTag = _teacher.isLateTimeIn(r?.timeIn)
                          ? ' (Late)'
                          : '';
                      final outTag = _teacher.isEarlyTimeOut(r?.timeOut)
                          ? ' (Early Out)'
                          : '';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.only(
                              left: 16, right: 8, top: 4, bottom: 4),
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.15),
                            foregroundColor: color,
                            child: Icon(r == null
                                ? Icons.person_outline
                                : Icons.check),
                          ),
                          title: Text(s.fullName),
                          subtitle: Text(
                            'Grade ${s.grade} — ${s.section} · LRN ${s.lrn}'
                            '${r?.timeIn != null ? '\nIn: ${formatTime12h(r!.timeIn)}$inTag' : ''}'
                            '${r?.timeOut != null ? '  Out: ${formatTime12h(r!.timeOut)}$outTag' : ''}',
                          ),
                          isThreeLine: r != null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (r != null)
                                IconButton(
                                  tooltip: 'Remove today\'s record',
                                  icon: const Icon(Icons.undo,
                                      color: ManaiColors.inkMuted),
                                  onPressed: () => _undo(s),
                                ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: color,
                                  minimumSize: const Size(92, 44),
                                ),
                                onPressed:
                                    label == 'Done' ? null : () => _mark(s),
                                child: Text(label),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
