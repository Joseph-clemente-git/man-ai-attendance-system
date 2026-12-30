class AttendanceRecord {
  final int? id;
  final int studentId;

  /// Date in yyyy-MM-dd.
  final String date;

  /// Times in HH:mm:ss (24h), null when not yet recorded.
  final String? timeIn;
  final String? timeOut;

  /// 'qr' or 'manual'.
  final String method;

  const AttendanceRecord({
    this.id,
    required this.studentId,
    required this.date,
    this.timeIn,
    this.timeOut,
    this.method = 'qr',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'student_id': studentId,
        'date': date,
        'time_in': timeIn,
        'time_out': timeOut,
        'method': method,
      };

  factory AttendanceRecord.fromMap(Map<String, Object?> map) =>
      AttendanceRecord(
        id: map['id'] as int?,
        studentId: map['student_id'] as int,
        date: map['date'] as String,
        timeIn: map['time_in'] as String?,
        timeOut: map['time_out'] as String?,
        method: (map['method'] as String?) ?? 'qr',
      );
}

/// Attendance row joined with the student it belongs to, used by reports.
class AttendanceEntry {
  final String date;
  final String lrn;
  final String studentName;
  final String? timeIn;
  final String? timeOut;
  final String method;

  const AttendanceEntry({
    required this.date,
    required this.lrn,
    required this.studentName,
    this.timeIn,
    this.timeOut,
    required this.method,
  });
}
