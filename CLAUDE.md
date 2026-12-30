# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> Before exploring broadly, check `C:\Users\Admin\Documents\AI\Knowledge\Projects\man-ai-attendance-system\Overview.md` (and its linked `Hubs/*.md`) — an auto-generated map of this codebase's module structure, kept in sync via `graphify update .`. Cheaper than re-deriving it from scratch.

## Project

Offline QR-code attendance app for Man-ai Elementary School (Flutter). All
data lives in a local SQLite database on the device — **no internet is used
at any point**, and no network permission is requested. Targets Android
(camera-based scanning) and Windows desktop (manual attendance,
imports/exports, printing QR cards).

The app is **one-teacher-one-class**: the whole student roster on a device
belongs to a single teacher's grade/section, set up via `TeacherProfileScreen`
on first run (right after the password) and editable later from Settings.

## Commands

```sh
flutter pub get                     # install dependencies
flutter run                         # run in debug on a connected device
flutter analyze                     # static analysis (flutter_lints)
flutter build apk --release         # release APK -> build/app/outputs/flutter-apk/app-release.apk
flutter build windows               # Windows desktop build
```

There is no `test/` directory yet — no automated test suite currently exists.
`dart run tool/gen_test_xlsx.dart` regenerates `test_import.xlsx`, a sample
workbook matching the import format, used for manually exercising the
Students import flow.

The Windows dev machine has Flutter at `C:\flutter`. Developer Mode must be
enabled (Settings → System → For developers) for plugin symlink support.

## Architecture

Straightforward layered Flutter app, no state-management library — screens
call services/DB directly and manage their own state with `setState`.

- `lib/db/database_helper.dart` — single `DatabaseHelper` singleton wrapping
  `sqflite`. Owns the schema (`students`, `attendance` tables) and every
  query; screens never touch SQL directly. `attendance` has a
  `UNIQUE(student_id, date)` constraint — each student gets exactly one row
  per day holding both `time_in` and `time_out`. Schema changes go through
  `onUpgrade` with incrementing `version`. `students.grade`/`section` are
  still real columns (kept in sync for every row via
  `setGradeSectionForAll`) but are no longer user-editable per student —
  see the single-class note below.
- `lib/models/` — plain data classes (`Student`, `AttendanceRecord`,
  `AttendanceEntry`, `Teacher`) with `toMap`/`fromMap` for SQLite rows (or
  plain fields for `Teacher`, which is prefs-backed, not a DB table).
  `Student.qrData` / `Student.lrnFromQr` define the QR payload format
  (`MANAI|<lrn>`) — the single source of truth for what makes a QR code
  valid for this app. `Teacher.isLateTimeIn` / `isEarlyTimeOut` compare a
  stored "HH:mm:ss" time against the teacher's operation hours.
- `lib/services/`
  - `auth_service.dart` — salted SHA-256 teacher password, stored via
    `shared_preferences`. Gates export, import, and settings (including the
    teacher profile); scanning attendance never requires it.
  - `teacher_service.dart` — the teacher profile (name, assigned
    grade/section, operation hours), also stored via `shared_preferences`.
    `saveProfile` is the only place that pushes a grade/section change out
    to every existing student row (`DatabaseHelper.setGradeSectionForAll`) —
    call it rather than writing prefs directly.
  - `excel_service.dart` — `.xlsx` import (student roster, matched/upserted
    by LRN — see `DatabaseHelper.upsertStudents`) and export (attendance
    reports, student template). Header-row detection is case-insensitive and
    tolerant of column order; see the doc comment on `parseStudents` for the
    accepted column set. Every imported row is assigned the caller-supplied
    `defaultGrade`/`defaultSection` (the teacher's) — there are no
    per-student Grade/Section columns.
  - `qr_card_service.dart` — renders designed student ID card images
    (PNG, no PDF/print dependency). The whole card — header band, logo,
    name, grade/section pill, LRN, QR code, drop shadow — is drawn by hand
    onto a `dart:ui.Canvas` (`renderCard`) and rasterized; `QrPainter.paint`
    from `qr_flutter` draws the QR code directly into that same canvas.
    `shareCards` renders one PNG per student into a temp dir and opens the
    system share sheet via `share_plus` — this is how both the single-student
    preview (`student_detail_screen.dart`) and the Students screen's batch
    "Share QR ID card images" menu action work.
  - `backup_service.dart` — full-data backup/restore, since this app has no
    server and an uninstall otherwise loses everything. A backup is one
    `.zip` (built with `package:archive`) containing `manifest.json`
    (identifies it as ours), a raw copy of the SQLite file
    (`DatabaseHelper.databasePath`), and `prefs.json` (every
    `shared_preferences` key dumped as-is — not a curated subset, so new
    pref keys are automatically included later without touching this file).
    `restoreBackup` **must** call `DatabaseHelper.instance.close()` before
    overwriting the `.db` file on disk (open connections + overwritten
    files corrupt), and both `createBackup`/`restoreBackup` leave `_db`
    null afterward so the next `database` access transparently reopens.
    The interactive flow (password gate → file pick → destructive-action
    confirmation → restore → `pushAndRemoveUntil` to a fresh `HomeScreen`
    so no screen holds stale in-memory state) lives in
    `lib/widgets/backup_actions.dart`, not the service — it's reused by
    both `settings_screen.dart` (`requirePassword: true`) and
    `setup_password_screen.dart`'s "Reinstalled? Restore a backup" link
    (`requirePassword: false`, since a fresh install has no password yet).
- `lib/utils/time_format.dart` — `formatTime12h` converts stored 24h
  "HH:mm:ss" strings to display strings like "8:00 AM". All attendance times
  are stored as 24h internally; format at the display/export boundary only.
- `lib/screens/` — one screen per flow (home, scan, manual attendance,
  students list/detail, present today, export, settings, first-run
  password + teacher profile setup). The attendance logic (first scan of the
  day = Time In, second = Time Out, reject unknown/foreign QR) lives in
  `scan_screen.dart`'s `_onDetect`, with a 3-second same-card debounce.
  `teacher_profile_screen.dart` is shared between first-run setup
  (`setup: true`, no back button, continues to `HomeScreen`) and editing from
  Settings (`setup: false`, password-gated by the caller, pops on save).
- `lib/theme.dart` — `ManaiColors` sampled from the school seal (blue, flame
  red, gold, laurel green, plus `ink`/`inkMuted`/`border` for text and
  outlines) and `buildManaiTheme()`, a Material 3 `ThemeData` with a
  deliberately larger type scale and generous touch targets — the primary
  users are teachers, not necessarily comfortable with small UI text. Every
  input/button/card/dialog/snackbar style is centralized here; prefer
  extending the theme over one-off styling in a screen, and reuse
  `ManaiColors` rather than hardcoding new colors.
- `lib/services/onboarding_service.dart` + `lib/widgets/module_intro.dart` —
  the first-time "how this screen works" walkthroughs. Each primary screen
  calls `ModuleIntro.maybeShow(context, moduleKey: '...', ...)` from a
  `WidgetsBinding.instance.addPostFrameCallback` in `initState`; it only
  displays if `OnboardingService.hasSeen(moduleKey)` is false, and the
  dialog's "Don't show this again" checkbox (checked by default) controls
  whether it marks itself seen. Settings → "Show tutorials again" calls
  `OnboardingService.resetAll()` to bring every intro back. When adding a
  new screen reachable from Home, give it a `moduleKey` and an intro
  following the existing screens' pattern.

### Data flow for attendance

`ScanScreen` decodes a QR → `Student.lrnFromQr` → `DatabaseHelper.studentByLrn`
→ `DatabaseHelper.recordFor(studentId, today)` → insert (Time In) or update
(Time Out) an `AttendanceRecord`. `ManualAttendanceScreen` follows the same
insert/update logic for the lost-card path, tagging `method: 'manual'`. Both
screens load the `Teacher` profile once (for operation hours) and flag a
Time In as Late / Time Out as Early via `Teacher.isLateTimeIn`/
`isEarlyTimeOut` — this is computed at display time, not stored.
`PresentTodayScreen` (opened by tapping the "Present today" home stat) and
`export_screen.dart` both go through `DatabaseHelper.entries()`, which joins
`attendance` with `students` and is the only place row formatting for
reports happens.

### First-run gate

`main.dart`'s `_StartGate` → `_ProfileGate` chain: no password →
`SetupPasswordScreen`; password set but no teacher profile →
`TeacherProfileScreen(setup: true)`; both set → `HomeScreen`. Keep this order
if you touch it — student import/add relies on a complete teacher profile
existing before it's reachable.
