import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../models/teacher.dart';

/// Stores the teacher's profile (name, assigned grade/section, and the
/// school's daily operation hours) in local preferences. This app is
/// single-class, so every student is implicitly in the teacher's
/// grade/section — there is nothing else to store per student.
class TeacherService {
  static const _firstKey = 'teacher_first_name';
  static const _middleKey = 'teacher_middle_name';
  static const _lastKey = 'teacher_last_name';
  static const _suffixKey = 'teacher_suffix';
  static const _gradeKey = 'teacher_grade';
  static const _sectionKey = 'teacher_section';
  static const _startKey = 'teacher_operation_start';
  static const _endKey = 'teacher_operation_end';

  static Future<bool> isProfileSet() async {
    final profile = await getProfile();
    return profile.isComplete;
  }

  static Future<Teacher> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    const defaults = Teacher();
    return Teacher(
      firstName: prefs.getString(_firstKey) ?? '',
      middleName: prefs.getString(_middleKey) ?? '',
      lastName: prefs.getString(_lastKey) ?? '',
      suffix: prefs.getString(_suffixKey) ?? '',
      grade: prefs.getString(_gradeKey) ?? '',
      section: prefs.getString(_sectionKey) ?? '',
      operationStart: prefs.getString(_startKey) ?? defaults.operationStart,
      operationEnd: prefs.getString(_endKey) ?? defaults.operationEnd,
    );
  }

  /// Saves the profile and, if the assigned grade/section changed, updates
  /// every existing student to match — the whole roster is one class.
  static Future<void> saveProfile(Teacher teacher) async {
    final prefs = await SharedPreferences.getInstance();
    final previous = await getProfile();
    await prefs.setString(_firstKey, teacher.firstName.trim());
    await prefs.setString(_middleKey, teacher.middleName.trim());
    await prefs.setString(_lastKey, teacher.lastName.trim());
    await prefs.setString(_suffixKey, teacher.suffix.trim());
    await prefs.setString(_gradeKey, teacher.grade.trim());
    await prefs.setString(_sectionKey, teacher.section.trim());
    await prefs.setString(_startKey, teacher.operationStart);
    await prefs.setString(_endKey, teacher.operationEnd);
    if (previous.grade != teacher.grade.trim() ||
        previous.section != teacher.section.trim()) {
      await DatabaseHelper.instance
          .setGradeSectionForAll(teacher.grade.trim(), teacher.section.trim());
    }
  }
}
