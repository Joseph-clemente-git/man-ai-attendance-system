import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/setup_password_screen.dart';
import 'screens/teacher_profile_screen.dart';
import 'services/auth_service.dart';
import 'services/teacher_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ManaiAttendanceApp());
}

class ManaiAttendanceApp extends StatelessWidget {
  const ManaiAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Man-ai Attendance',
      debugShowCheckedModeBanner: false,
      theme: buildManaiTheme(),
      home: const _StartGate(),
    );
  }
}

/// On first launch the teacher must set the password used to protect
/// exports and settings, then fill in the teacher profile (name, assigned
/// grade/section, operation hours). After that the app opens straight to
/// the home screen — scanning attendance never requires a password.
class _StartGate extends StatelessWidget {
  const _StartGate();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.isPasswordSet(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data! ? const _ProfileGate() : const SetupPasswordScreen();
      },
    );
  }
}

class _ProfileGate extends StatelessWidget {
  const _ProfileGate();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: TeacherService.isProfileSet(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data!
            ? const HomeScreen()
            : const TeacherProfileScreen(setup: true);
      },
    );
  }
}
