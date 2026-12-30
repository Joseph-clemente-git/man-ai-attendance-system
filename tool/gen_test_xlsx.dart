import 'dart:io';
import 'package:excel/excel.dart';

void main() {
  final excel = Excel.createExcel();
  final sheet = excel['Students'];
  excel.setDefaultSheet('Students');
  sheet.appendRow([
    TextCellValue('Grade'),
    TextCellValue('Section'),
    TextCellValue('First Name'),
    TextCellValue('Middle Name'),
    TextCellValue('Last Name'),
    TextCellValue('Suffix'),
    TextCellValue('LRN'),
  ]);
  sheet.appendRow([
    TextCellValue('3'),
    TextCellValue('Rizal'),
    TextCellValue('Juan'),
    TextCellValue('Santos'),
    TextCellValue('Dela Cruz'),
    TextCellValue('Jr.'),
    TextCellValue('123456789012'),
  ]);
  final bytes = excel.encode()!;
  File('test_import.xlsx').writeAsBytesSync(bytes, flush: true);
  stdout.writeln('wrote test_import.xlsx (${bytes.length} bytes)');
}
