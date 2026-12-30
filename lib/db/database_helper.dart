import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  static const _fileName = 'manai_attendance.db';

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  /// Path to the raw SQLite file on disk — used by [BackupService] to copy
  /// the database in and out of backup archives. Close the connection via
  /// [close] before reading/overwriting this file directly.
  Future<String> get databasePath async {
    final dir = await getDatabasesPath();
    return join(dir, _fileName);
  }

  /// Closes the current connection (if open) so the underlying file can be
  /// safely read or overwritten. The next call to [database] transparently
  /// reopens it.
  Future<void> close() async {
    final db = _db;
    if (db != null) {
      _db = null;
      await db.close();
    }
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      join(dir, _fileName),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE students (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lrn TEXT NOT NULL UNIQUE,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            middle_name TEXT NOT NULL DEFAULT '',
            suffix TEXT NOT NULL DEFAULT '',
            grade TEXT NOT NULL,
            section TEXT NOT NULL,
            sex TEXT NOT NULL DEFAULT '',
            active INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE attendance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
            date TEXT NOT NULL,
            time_in TEXT,
            time_out TEXT,
            method TEXT NOT NULL DEFAULT 'qr',
            UNIQUE(student_id, date)
          )
        ''');
        await db
            .execute('CREATE INDEX idx_attendance_date ON attendance(date)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              "ALTER TABLE students ADD COLUMN suffix TEXT NOT NULL DEFAULT ''");
        }
      },
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  // ---------------- Students ----------------

  Future<int> insertStudent(Student student) async {
    final db = await database;
    return db.insert('students', student.toMap()..remove('id'));
  }

  Future<void> updateStudent(Student student) async {
    final db = await database;
    await db.update('students', student.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [student.id]);
  }

  Future<void> deleteStudent(int id) async {
    final db = await database;
    await db.delete('students', where: 'id = ?', whereArgs: [id]);
  }

  Future<Student?> studentByLrn(String lrn) async {
    final db = await database;
    final rows = await db.query('students',
        where: 'lrn = ?', whereArgs: [lrn], limit: 1);
    return rows.isEmpty ? null : Student.fromMap(rows.first);
  }

  Future<List<Student>> students({String? search}) async {
    final db = await database;
    final where = <String>['active = 1'];
    final args = <Object?>[];
    if (search != null && search.trim().isNotEmpty) {
      where.add('(first_name LIKE ? OR last_name LIKE ? OR lrn LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q, q]);
    }
    final rows = await db.query('students',
        where: where.join(' AND '),
        whereArgs: args,
        orderBy: 'last_name, first_name');
    return rows.map(Student.fromMap).toList();
  }

  /// Sets grade/section on every student — this app is single-class, so the
  /// whole roster always matches the teacher's assigned grade/section.
  Future<void> setGradeSectionForAll(String grade, String section) async {
    final db = await database;
    await db.update('students', {'grade': grade, 'section': section});
  }

  /// Inserts or updates students by LRN. Returns (inserted, updated).
  Future<(int, int)> upsertStudents(List<Student> list) async {
    final db = await database;
    var inserted = 0;
    var updated = 0;
    await db.transaction((txn) async {
      for (final s in list) {
        final existing = await txn.query('students',
            where: 'lrn = ?', whereArgs: [s.lrn], limit: 1);
        if (existing.isEmpty) {
          await txn.insert('students', s.toMap()..remove('id'));
          inserted++;
        } else {
          await txn.update('students', s.toMap()..remove('id'),
              where: 'lrn = ?', whereArgs: [s.lrn]);
          updated++;
        }
      }
    });
    return (inserted, updated);
  }

  // ---------------- Attendance ----------------

  Future<AttendanceRecord?> recordFor(int studentId, String date) async {
    final db = await database;
    final rows = await db.query('attendance',
        where: 'student_id = ? AND date = ?',
        whereArgs: [studentId, date],
        limit: 1);
    return rows.isEmpty ? null : AttendanceRecord.fromMap(rows.first);
  }

  Future<void> insertRecord(AttendanceRecord record) async {
    final db = await database;
    await db.insert('attendance', record.toMap()..remove('id'));
  }

  Future<void> updateRecord(AttendanceRecord record) async {
    final db = await database;
    await db.update('attendance', record.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [record.id]);
  }

  Future<void> deleteRecord(int id) async {
    final db = await database;
    await db.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  /// Set of student ids already marked present on [date].
  Future<Set<int>> presentStudentIds(String date) async {
    final db = await database;
    final rows = await db.query('attendance',
        columns: ['student_id'], where: 'date = ?', whereArgs: [date]);
    return rows.map((r) => r['student_id'] as int).toSet();
  }

  Future<int> presentCount(String date) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM attendance WHERE date = ?', [date]);
    return rows.first['c'] as int;
  }

  Future<int> studentCount() async {
    final db = await database;
    final rows = await db
        .rawQuery('SELECT COUNT(*) AS c FROM students WHERE active = 1');
    return rows.first['c'] as int;
  }

  /// Attendance entries joined with student info, filtered for reports.
  Future<List<AttendanceEntry>> entries({
    required String fromDate,
    required String toDate,
  }) async {
    final db = await database;
    final where = <String>['a.date >= ?', 'a.date <= ?'];
    final args = <Object?>[fromDate, toDate];
    final rows = await db.rawQuery('''
      SELECT a.date, a.time_in, a.time_out, a.method,
             s.lrn, s.first_name, s.last_name, s.middle_name, s.suffix
      FROM attendance a
      JOIN students s ON s.id = a.student_id
      WHERE ${where.join(' AND ')}
      ORDER BY a.date, s.last_name, s.first_name
    ''', args);
    return rows.map((r) {
      final middle = (r['middle_name'] as String?) ?? '';
      final mi = middle.trim().isEmpty ? '' : ' ${middle.trim()[0]}.';
      final suffix = (r['suffix'] as String?) ?? '';
      final suf = suffix.trim().isEmpty ? '' : ' ${suffix.trim()}';
      return AttendanceEntry(
        date: r['date'] as String,
        lrn: r['lrn'] as String,
        studentName: '${r['last_name']}, ${r['first_name']}$mi$suf',
        timeIn: r['time_in'] as String?,
        timeOut: r['time_out'] as String?,
        method: (r['method'] as String?) ?? 'qr',
      );
    }).toList();
  }
}
