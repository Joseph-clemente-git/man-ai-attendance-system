import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/student.dart';
import '../models/teacher.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../utils/time_format.dart';
import '../widgets/module_intro.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  String? _lastLrn;
  DateTime _lastScanAt = DateTime.fromMillisecondsSinceEpoch(0);
  _ScanFeedback? _feedback;
  Timer? _feedbackTimer;
  Teacher _teacher = const Teacher();

  @override
  void initState() {
    super.initState();
    TeacherService.getProfile().then((t) {
      if (mounted) setState(() => _teacher = t);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'scan',
        icon: Icons.qr_code_scanner,
        color: ManaiColors.blue,
        title: 'Scan QR Attendance',
        message: 'Point the camera at a student\'s QR card. No need to '
            'press anything — it scans automatically.',
        tips: const [
          'First scan of the day records Time In.',
          'Second scan of the same day records Time Out.',
          'A red message means the code isn\'t a Man-ai student card.',
          'Use the flashlight icon in low light, or the camera-switch icon for the front camera.',
        ],
      );

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;

    final lrn = Student.lrnFromQr(raw);
    if (lrn == null) {
      _show(_ScanFeedback.error('Not a Man-ai student QR code'));
      return;
    }

    // Debounce: ignore the same card re-read within 3 seconds.
    final now = DateTime.now();
    if (lrn == _lastLrn && now.difference(_lastScanAt).inSeconds < 3) return;
    _lastLrn = lrn;
    _lastScanAt = now;

    final student = await DatabaseHelper.instance.studentByLrn(lrn);
    if (student == null) {
      _show(_ScanFeedback.error('LRN $lrn is not in the student list'));
      return;
    }

    final date = DateFormat('yyyy-MM-dd').format(now);
    final time = DateFormat('HH:mm:ss').format(now);
    final display = formatTime12h(time);
    final existing =
        await DatabaseHelper.instance.recordFor(student.id!, date);

    if (existing == null) {
      await DatabaseHelper.instance.insertRecord(AttendanceRecord(
        studentId: student.id!,
        date: date,
        timeIn: time,
        method: 'qr',
      ));
      final late = _teacher.isLateTimeIn(time) ? ' (Late)' : '';
      _show(_ScanFeedback.success(student, 'TIME IN — $display$late'));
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
      _show(_ScanFeedback.info(student, 'TIME OUT — $display$early'));
    } else {
      _show(_ScanFeedback.info(
          student, 'Already timed in and out today'));
    }
  }

  void _show(_ScanFeedback feedback) {
    if (!mounted) return;
    setState(() => _feedback = feedback);
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Aiming frame
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: ManaiColors.gold, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          if (_feedback != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: _FeedbackCard(feedback: _feedback!),
            ),
        ],
      ),
    );
  }
}

class _ScanFeedback {
  final String title;
  final String message;
  final Color color;
  final IconData icon;

  _ScanFeedback._(this.title, this.message, this.color, this.icon);

  factory _ScanFeedback.success(Student s, String msg) => _ScanFeedback._(
      s.fullName, '$msg\nGrade ${s.grade} — ${s.section}',
      ManaiColors.laurel, Icons.check_circle);

  factory _ScanFeedback.info(Student s, String msg) => _ScanFeedback._(
      s.fullName, '$msg\nGrade ${s.grade} — ${s.section}',
      ManaiColors.blue, Icons.info);

  factory _ScanFeedback.error(String msg) =>
      _ScanFeedback._('Scan failed', msg, ManaiColors.flameRed, Icons.error);
}

class _FeedbackCard extends StatelessWidget {
  final _ScanFeedback feedback;
  const _FeedbackCard({required this.feedback});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: feedback.color,
      elevation: 6,
      shadowColor: Colors.black45,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(feedback.icon, color: Colors.white, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(feedback.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18)),
                  const SizedBox(height: 2),
                  Text(feedback.message,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 15, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
