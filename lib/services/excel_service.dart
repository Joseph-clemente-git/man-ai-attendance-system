import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';
import '../models/teacher.dart';
import '../utils/time_format.dart';

class ImportResult {
  final List<Student> students;
  final List<String> errors;
  const ImportResult(this.students, this.errors);
}

/// Reads and writes .xlsx files. Everything runs locally.
class ExcelService {
  /// Parses an Excel file of students. Every row is assigned
  /// [defaultGrade]/[defaultSection] — this app is single-class, so the
  /// whole roster belongs to the teacher's assigned grade/section.
  ///
  /// Expected header row (case-insensitive, order does not matter):
  ///   First Name | Middle Name | Last Name | Suffix | LRN
  /// (Sex is also accepted if present.) A single "Name" column
  /// ("Last, First M.") is also accepted in place of the separate name
  /// columns. This matches the columns produced by [exportStudentTemplate].
  static ImportResult parseStudents(List<int> bytes,
      {required String defaultGrade, required String defaultSection}) {
    final errors = <String>[];
    final students = <Student>[];

    final excel = Excel.decodeBytes(bytes);
    for (final sheetName in excel.tables.keys) {
      final sheet = excel.tables[sheetName]!;
      if (sheet.rows.isEmpty) continue;

      // Locate the header row (first row containing "lrn").
      var headerIndex = -1;
      Map<String, int> cols = {};
      for (var r = 0; r < sheet.rows.length && r < 10; r++) {
        final headers = sheet.rows[r]
            .map((c) => c?.value?.toString().trim().toLowerCase() ?? '')
            .toList();
        if (headers.contains('lrn')) {
          headerIndex = r;
          for (var i = 0; i < headers.length; i++) {
            if (headers[i].isNotEmpty) cols[headers[i]] = i;
          }
          break;
        }
      }
      if (headerIndex == -1) {
        errors.add('Sheet "$sheetName": no header row with an "LRN" column.');
        continue;
      }

      String cell(List<Data?> row, String name) {
        final idx = cols[name];
        if (idx == null || idx >= row.length) return '';
        final v = row[idx]?.value;
        if (v == null) return '';
        final s = v.toString().trim();
        // Excel often stores LRNs as numbers like 1.2345E11 — undo that.
        if (name == 'lrn') {
          final d = double.tryParse(s);
          if (d != null && s.contains('.')) return d.toInt().toString();
        }
        return s;
      }

      for (var r = headerIndex + 1; r < sheet.rows.length; r++) {
        final row = sheet.rows[r];
        final lrn = cell(row, 'lrn');
        if (lrn.isEmpty) continue;

        var first = cell(row, 'first name');
        var last = cell(row, 'last name');
        var middle = cell(row, 'middle name');
        final suffix = cell(row, 'suffix');
        if (first.isEmpty && last.isEmpty) {
          final name = cell(row, 'name');
          if (name.contains(',')) {
            final parts = name.split(',');
            last = parts[0].trim();
            first = parts.sublist(1).join(',').trim();
          } else {
            first = name;
          }
        }
        if (first.isEmpty && last.isEmpty) {
          errors.add('Sheet "$sheetName" row ${r + 1}: LRN $lrn has no name.');
          continue;
        }

        students.add(Student(
          lrn: lrn,
          firstName: first,
          lastName: last,
          middleName: middle,
          suffix: suffix,
          grade: defaultGrade,
          section: defaultSection,
          sex: cell(row, 'sex'),
        ));
      }
    }
    return ImportResult(students, errors);
  }

  /// Builds an attendance report workbook and saves it to the app documents
  /// folder. Returns the saved file. [teacher] supplies the class name for
  /// the report header and the operation hours used to flag Late/Early Out
  /// in the Remarks column.
  static Future<File> exportAttendance({
    required List<AttendanceEntry> entries,
    required String fromDate,
    required String toDate,
    required Teacher teacher,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Attendance'];
    excel.setDefaultSheet('Attendance');

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1B3C8F'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    sheet.appendRow([
      TextCellValue('Man-ai Elementary School — Attendance Report'),
    ]);
    sheet.appendRow([
      TextCellValue('Grade ${teacher.grade} — ${teacher.section} '
          '(Teacher: ${teacher.fullName})'),
    ]);
    sheet.appendRow([TextCellValue('Period: $fromDate to $toDate')]);
    sheet.appendRow([]);

    const headers = [
      'Date', 'LRN', 'Student Name',
      'Time In', 'Time Out', 'Method', 'Remarks',
    ];
    sheet.appendRow(headers.map(TextCellValue.new).toList());
    final headerRow = sheet.maxRows - 1;
    for (var c = 0; c < headers.length; c++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: headerRow))
          .cellStyle = headerStyle;
    }

    for (final e in entries) {
      final remarks = [
        if (teacher.isLateTimeIn(e.timeIn)) 'Late',
        if (teacher.isEarlyTimeOut(e.timeOut)) 'Early Out',
      ].join(', ');
      sheet.appendRow([
        TextCellValue(e.date),
        TextCellValue(e.lrn),
        TextCellValue(e.studentName),
        TextCellValue(formatTime12h(e.timeIn)),
        TextCellValue(formatTime12h(e.timeOut)),
        TextCellValue(e.method.toUpperCase()),
        TextCellValue(remarks),
      ]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}${Platform.pathSeparator}attendance_${fromDate}_to_$toDate.xlsx');
    await file.writeAsBytes(excel.encode()!, flush: true);
    return file;
  }

  /// Builds a blank student import template workbook and saves it to the
  /// app documents folder. Its columns match what [parseStudents] expects.
  static Future<File> exportStudentTemplate() async {
    final excel = Excel.createExcel();
    final sheet = excel['Students'];
    excel.setDefaultSheet('Students');

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1B3C8F'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    const headers = [
      'First Name', 'Middle Name', 'Last Name', 'Suffix', 'LRN',
    ];
    sheet.appendRow(headers.map(TextCellValue.new).toList());
    for (var c = 0; c < headers.length; c++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0))
          .cellStyle = headerStyle;
      sheet.setColumnWidth(c, 16);
    }

    final dir = await getApplicationDocumentsDirectory();
    final file =
        File('${dir.path}${Platform.pathSeparator}student_import_template.xlsx');
    await file.writeAsBytes(excel.encode()!, flush: true);
    return file;
  }
}
