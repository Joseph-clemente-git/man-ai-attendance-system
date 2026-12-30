import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../theme.dart';
import '../widgets/module_intro.dart';
import '../widgets/school_logo.dart';
import 'export_screen.dart';
import 'manual_attendance_screen.dart';
import 'present_today_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';
import 'students_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _students = 0;
  int _presentToday = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'home',
        icon: Icons.home_outlined,
        color: ManaiColors.blue,
        title: 'Welcome to Man-ai Attendance',
        message: 'This app records student attendance and works fully '
            'offline — nothing ever leaves this device.',
        tips: const [
          'Tap "Scan QR Attendance" every morning and afternoon to record time in / time out.',
          'Lost a QR card? Use "Manual Attendance" to search by name instead.',
          'Tap the "Present today" card any time to see who has arrived.',
          'The gear icon (top right) has your password and class settings.',
        ],
      );

  Future<void> _refresh() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final students = await DatabaseHelper.instance.studentCount();
    final present = await DatabaseHelper.instance.presentCount(today);
    if (!mounted) return;
    setState(() {
      _students = students;
      _presentToday = present;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, MMMM d, y').format(DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  const SchoolLogo(size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Man-ai Elementary School',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: ManaiColors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(today,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => _open(const SettingsScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Enrolled',
                      value: '$_students',
                      icon: Icons.groups_outlined,
                      color: ManaiColors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Present today',
                      value: '$_presentToday',
                      icon: Icons.how_to_reg_outlined,
                      color: ManaiColors.laurel,
                      onTap: () => _open(const PresentTodayScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _MenuButton(
                icon: Icons.qr_code_scanner,
                color: ManaiColors.blue,
                title: 'Scan QR Attendance',
                subtitle: 'Scan student QR codes for time in / time out',
                onTap: () => _open(const ScanScreen()),
              ),
              _MenuButton(
                icon: Icons.fact_check_outlined,
                color: ManaiColors.flameRed,
                title: 'Manual Attendance',
                subtitle: 'Lost or forgotten QR? Search by name or LRN',
                onTap: () => _open(const ManualAttendanceScreen()),
              ),
              _MenuButton(
                icon: Icons.school_outlined,
                color: ManaiColors.laurel,
                title: 'Students',
                subtitle: 'Manage students, import Excel, print QR ID cards',
                onTap: () => _open(const StudentsScreen()),
              ),
              _MenuButton(
                icon: Icons.file_download_outlined,
                color: ManaiColors.gold,
                title: 'Export Attendance',
                subtitle: 'Excel report by date range (teacher password)',
                onTap: () => _open(const ExportScreen()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                                fontWeight: FontWeight.bold, color: color)),
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right, color: color.withValues(alpha: 0.6)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuButton(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.12),
                foregroundColor: color,
                child: Icon(icon, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color.withValues(alpha: 0.6)),
            ],
          ),
        ),
      ),
    );
  }
}
