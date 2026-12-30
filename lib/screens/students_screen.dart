import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:share_plus/share_plus.dart';

import '../db/database_helper.dart';
import '../models/student.dart';
import '../services/excel_service.dart';
import '../services/qr_card_service.dart';
import '../services/teacher_service.dart';
import '../theme.dart';
import '../widgets/module_intro.dart';
import '../widgets/password_dialog.dart';
import 'student_detail_screen.dart';

enum _StudentsMenuAction { template, import, cards }

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchController = TextEditingController();
  List<Student> _students = [];

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIntro());
  }

  Future<void> _showIntro() => ModuleIntro.maybeShow(
        context,
        moduleKey: 'students',
        icon: Icons.school_outlined,
        color: ManaiColors.laurel,
        title: 'Students',
        message: 'This is your class roster. Add students one at a time, '
            'or import a whole list from an Excel file.',
        tips: const [
          'Tap "Add Student" to enter one student.',
          'Use the menu (top right) to import from Excel or share QR ID card images.',
          'Tap a student to view, preview, or share their QR card.',
          'The pencil icon lets you fix a name or LRN.',
        ],
      );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final students =
        await DatabaseHelper.instance.students(search: _searchController.text);
    if (!mounted) return;
    setState(() => _students = students);
  }

  Future<void> _importExcel() async {
    if (!await askTeacherPassword(context,
        reason: 'Importing students requires the teacher password.')) {
      return;
    }
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true,
    );
    final bytes = picked?.files.firstOrNull?.bytes;
    if (bytes == null) return;

    final teacher = await TeacherService.getProfile();
    final result = ExcelService.parseStudents(bytes,
        defaultGrade: teacher.grade, defaultSection: teacher.section);
    if (!mounted) return;

    if (result.students.isEmpty) {
      _showImportSummary(0, 0, result.errors,
          hint: 'No students found. The file needs a header row with '
              'columns: First Name, Middle Name, Last Name, Suffix, LRN. '
              'Use the export template button (top right) to get a file '
              'with the right columns.');
      return;
    }

    final (inserted, updated) =
        await DatabaseHelper.instance.upsertStudents(result.students);
    await _load();
    if (!mounted) return;
    _showImportSummary(inserted, updated, result.errors);
  }

  Future<void> _exportTemplate() async {
    final file = await ExcelService.exportStudentTemplate();
    if (!mounted) return;
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      subject: 'Student Import Template',
    ));
  }

  void _showImportSummary(int inserted, int updated, List<String> errors,
      {String? hint}) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Result'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Added: $inserted\nUpdated: $updated'),
              if (hint != null) ...[const SizedBox(height: 8), Text(hint)],
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Skipped rows (${errors.length}):',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                ...errors.take(10).map((e) => Text('• $e')),
                if (errors.length > 10) Text('…and ${errors.length - 10} more'),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _shareCards() async {
    if (_students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No students to share — add or import some first.')));
      return;
    }
    await QrCardService.shareCards(_students);
  }

  void _handleMenu(_StudentsMenuAction action) {
    switch (action) {
      case _StudentsMenuAction.template:
        _exportTemplate();
      case _StudentsMenuAction.import:
        _importExcel();
      case _StudentsMenuAction.cards:
        _shareCards();
    }
  }

  Future<void> _addOrEdit([Student? student]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _StudentFormDialog(student: student),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          PopupMenuButton<_StudentsMenuAction>(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert),
            onSelected: _handleMenu,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _StudentsMenuAction.import,
                child: ListTile(
                  leading: Icon(Icons.upload_file, color: ManaiColors.blue),
                  title: Text('Import from Excel'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _StudentsMenuAction.template,
                child: ListTile(
                  leading:
                      Icon(Icons.description_outlined, color: ManaiColors.blue),
                  title: Text('Get import template'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _StudentsMenuAction.cards,
                child: ListTile(
                  leading: Icon(Icons.image_outlined, color: ManaiColors.blue),
                  title: Text('Share QR ID card images'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEdit(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Student'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search name or LRN…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _load(),
            ),
          ),
          Expanded(
            child: _students.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.groups_outlined,
                              size: 56,
                              color:
                                  ManaiColors.inkMuted.withValues(alpha: 0.6)),
                          const SizedBox(height: 12),
                          Text('No students yet',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap "Add Student" below, or use the menu (top '
                            'right) to import a whole class from an Excel '
                            'file.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: ManaiColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                    itemCount: _students.length,
                    itemBuilder: (context, i) {
                      final s = _students[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.only(
                              left: 16, right: 4, top: 4, bottom: 4),
                          leading: const CircleAvatar(
                            backgroundColor: ManaiColors.surfaceTint,
                            foregroundColor: ManaiColors.blue,
                            child: Icon(Icons.qr_code_2),
                          ),
                          title: Text(s.fullName),
                          subtitle: Text('LRN ${s.lrn}'),
                          trailing: IconButton(
                            tooltip: 'Edit student',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _addOrEdit(s),
                          ),
                          onTap: () async {
                            await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) =>
                                    StudentDetailScreen(student: s)));
                            _load();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _StudentFormDialog extends StatefulWidget {
  final Student? student;
  const _StudentFormDialog({this.student});

  @override
  State<_StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends State<_StudentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _lrn = TextEditingController(text: widget.student?.lrn);
  late final _first = TextEditingController(text: widget.student?.firstName);
  late final _last = TextEditingController(text: widget.student?.lastName);
  late final _middle = TextEditingController(text: widget.student?.middleName);
  late final _suffix = TextEditingController(text: widget.student?.suffix);

  @override
  void dispose() {
    for (final c in [_lrn, _first, _last, _middle, _suffix]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // Single-class app: every student belongs to the teacher's assigned
    // grade/section.
    final teacher = await TeacherService.getProfile();
    final student = Student(
      id: widget.student?.id,
      lrn: _lrn.text.trim(),
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      middleName: _middle.text.trim(),
      suffix: _suffix.text.trim(),
      grade: teacher.grade,
      section: teacher.section,
    );
    try {
      if (student.id == null) {
        await DatabaseHelper.instance.insertStudent(student);
      } else {
        await DatabaseHelper.instance.updateStudent(student);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not save — is the LRN already used? ($e)'),
        backgroundColor: ManaiColors.flameRed,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? 'Required' : null;
    return AlertDialog(
      title: Text(widget.student == null ? 'Add Student' : 'Edit Student'),
      // AlertDialog otherwise shrink-wraps to its content's intrinsic
      // width, which leaves plain TextFormFields cramped and narrow —
      // force it to use the full width the dialog theme's inset allows.
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                    controller: _lrn,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontSize: 17),
                    decoration: const InputDecoration(
                      labelText: 'LRN',
                      helperText: '12-digit Learner Reference Number',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: required),
                const SizedBox(height: 14),
                TextFormField(
                    controller: _last,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(fontSize: 17),
                    decoration: const InputDecoration(
                        labelText: 'Last name',
                        prefixIcon: Icon(Icons.person_outline)),
                    validator: required),
                const SizedBox(height: 14),
                TextFormField(
                    controller: _first,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(fontSize: 17),
                    decoration: const InputDecoration(
                        labelText: 'First name',
                        prefixIcon: Icon(Icons.person_outline)),
                    validator: required),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _middle,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 17),
                  decoration: const InputDecoration(
                      labelText: 'Middle name (optional)',
                      prefixIcon: Icon(Icons.person_outline)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _suffix,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 17),
                  decoration: const InputDecoration(
                      labelText: 'Suffix (optional, e.g. Jr., III)',
                      prefixIcon: Icon(Icons.person_outline)),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
