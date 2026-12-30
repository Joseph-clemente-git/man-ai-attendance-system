import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/teacher.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../utils/time_format.dart';
import '../widgets/module_intro.dart';

/// Drill-down for the "Present today" stat on the home screen: everyone
/// who has timed in (and/or out) so far today.
class PresentTodayScreen extends StatefulWidget {
  const PresentTodayScreen({super.key});

  @override
  State<PresentTodayScreen> createState() => _PresentTodayScreenState();
}

class _PresentTodayScreenState extends State<PresentTodayScreen> {
  List<AttendanceEntry> _entries = [];
  Teacher _teacher = const Teacher();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'present_today',
        icon: Icons.how_to_reg_outlined,
        color: ManaiColors.laurel,
        title: 'Present Today',
        message: 'Everyone who has scanned or been marked in today shows '
            'up here, updated live.',
        tips: const [
          'A "Late" tag means they arrived after school starts.',
          'An "Early Out" tag means they left before school ends.',
          'Pull down to refresh the list.',
        ],
      );

  Future<void> _load() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final teacher = await TeacherService.getProfile();
    final entries = await DatabaseHelper.instance
        .entries(fromDate: today, toDate: today);
    if (!mounted) return;
    setState(() {
      _teacher = teacher;
      _entries = entries;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, MMMM d, y').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Present Today')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _entries.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 40),
                            Icon(Icons.hourglass_empty,
                                size: 56,
                                color:
                                    ManaiColors.inkMuted.withValues(alpha: 0.6)),
                            const SizedBox(height: 12),
                            const Text(
                              'No one has been marked present yet today.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _entries.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(today,
                                  style: Theme.of(context).textTheme.bodySmall),
                              Text(
                                '${_entries.length} present',
                                style: const TextStyle(
                                    color: ManaiColors.laurel,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13),
                              ),
                            ],
                          ),
                        );
                      }
                      final e = _entries[i - 1];
                      final late = _teacher.isLateTimeIn(e.timeIn);
                      final early = _teacher.isEarlyTimeOut(e.timeOut);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          leading: CircleAvatar(
                            backgroundColor:
                                ManaiColors.laurel.withValues(alpha: 0.15),
                            foregroundColor: ManaiColors.laurel,
                            child: const Icon(Icons.check),
                          ),
                          title: Text(e.studentName),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Text('LRN ${e.lrn}',
                                    style: const TextStyle(
                                        color: ManaiColors.inkMuted,
                                        fontSize: 13.5)),
                                if (e.timeIn != null)
                                  Text('· In ${formatTime12h(e.timeIn)}',
                                      style: const TextStyle(fontSize: 13.5)),
                                if (late) const _Tag('Late', ManaiColors.gold),
                                if (e.timeOut != null)
                                  Text('· Out ${formatTime12h(e.timeOut)}',
                                      style: const TextStyle(fontSize: 13.5)),
                                if (early)
                                  const _Tag('Early Out', ManaiColors.flameRed),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
