/// The single teacher/class profile this device is set up for. The app is
/// one-teacher-one-class: every student belongs to [grade]/[section].
class Teacher {
  final String firstName;
  final String middleName;
  final String lastName;
  final String suffix;
  final String grade;
  final String section;

  /// 24h "HH:mm" time the school day starts / ends, used to flag late
  /// time-ins and early time-outs.
  final String operationStart;
  final String operationEnd;

  const Teacher({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.suffix = '',
    this.grade = '',
    this.section = '',
    this.operationStart = '07:30',
    this.operationEnd = '16:30',
  });

  String get fullName {
    final mi = middleName.trim().isEmpty ? '' : ' ${middleName.trim()[0]}.';
    final suf = suffix.trim().isEmpty ? '' : ' ${suffix.trim()}';
    return '$lastName, $firstName$mi$suf';
  }

  bool get isComplete =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      grade.trim().isNotEmpty &&
      section.trim().isNotEmpty;

  static int _minutesOf(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  /// True if [timeIn] ("HH:mm:ss") is after the operation start time.
  bool isLateTimeIn(String? timeIn) {
    if (timeIn == null || timeIn.isEmpty) return false;
    return _minutesOf(timeIn) > _minutesOf(operationStart);
  }

  /// True if [timeOut] ("HH:mm:ss") is before the operation end time.
  bool isEarlyTimeOut(String? timeOut) {
    if (timeOut == null || timeOut.isEmpty) return false;
    return _minutesOf(timeOut) < _minutesOf(operationEnd);
  }
}
