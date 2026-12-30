import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../models/student.dart';
import '../theme.dart';

/// Renders printable-quality student QR ID card images (PNG) and shares
/// them — no PDF, no print dialog, just an image the teacher can save or
/// send. Works fully offline.
class QrCardService {
  QrCardService._();

  // Card size in pixels (~300 DPI at CR80 badge proportions), plus a margin
  // around it so the drop shadow has room to render.
  static const double _cardW = 1200;
  static const double _cardH = 820;
  static const double _margin = 48;

  static ui.Image? _logoCache;

  static Future<ui.Image?> _loadLogo() async {
    if (_logoCache != null) return _logoCache;
    try {
      final data = await rootBundle
          .load('assets/AppIcons/android/mipmap-xxxhdpi/ic_launcher.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _logoCache = frame.image;
      return _logoCache;
    } catch (_) {
      return null; // Logo asset missing — cards still render without it.
    }
  }

  /// Renders one student's ID card and returns PNG bytes.
  static Future<Uint8List> renderCard(
    Student student, {
    String schoolName = 'Man-ai Elementary School',
    String district =
        'Southwest District · Man-ai, Tignapoloan · Cagayan de Oro City',
  }) async {
    final logo = await _loadLogo();
    final totalW = _cardW + _margin * 2;
    final totalH = _cardH + _margin * 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, totalW, totalH));

    // Soft drop shadow so the card reads as a floating badge, not a flat
    // rectangle, when viewed or shared as a standalone image.
    final cardRect = Rect.fromLTWH(_margin, _margin, _cardW, _cardH);
    final shadowRRect =
        RRect.fromRectAndRadius(cardRect, const Radius.circular(40));
    canvas.drawRRect(
      shadowRRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

    canvas.save();
    canvas.translate(_margin, _margin);
    _paintCardContent(canvas, student, logo, schoolName, district);
    canvas.restore();

    final picture = recorder.endRecording();
    final image = await picture.toImage(totalW.round(), totalH.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  static void _paintCardContent(Canvas canvas, Student s, ui.Image? logo,
      String schoolName, String district) {
    final cardRect = Rect.fromLTWH(0, 0, _cardW, _cardH);
    final rrect = RRect.fromRectAndRadius(cardRect, const Radius.circular(40));

    canvas.drawRRect(rrect, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipRRect(rrect);

    // ---- Header band ----
    const headerH = 210.0;
    canvas.drawRect(
        const Rect.fromLTWH(0, 0, _cardW, headerH), Paint()..color = ManaiColors.blue);
    canvas.drawRect(Rect.fromLTWH(0, headerH, _cardW, 10),
        Paint()..color = ManaiColors.gold);

    const logoSize = 130.0;
    const headerTextX = 48 + logoSize + 28;
    if (logo != null) {
      paintImage(
        canvas: canvas,
        rect: const Rect.fromLTWH(48, 40, logoSize, logoSize),
        image: logo,
        fit: BoxFit.contain,
      );
    }
    _text(canvas, schoolName, const Offset(headerTextX, 48),
        style: const TextStyle(
            color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold),
        maxWidth: _cardW - headerTextX - 48,
        maxLines: 2);
    _text(canvas, 'STUDENT ATTENDANCE ID', const Offset(headerTextX, 118),
        style: const TextStyle(
            color: ManaiColors.gold,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.2),
        maxWidth: _cardW - headerTextX - 48);
    _text(canvas, district, const Offset(headerTextX, 156),
        style:
            TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 18),
        maxWidth: _cardW - headerTextX - 48,
        maxLines: 2);

    // ---- Body ----
    const bodyTop = headerH + 10 + 40;
    const leftX = 48.0;
    const qrPanelSize = 440.0;
    const qrPanelX = _cardW - 48 - qrPanelSize;
    const leftColWidth = qrPanelX - 32 - leftX;

    _text(canvas, s.fullName, const Offset(leftX, bodyTop),
        style: const TextStyle(
            color: ManaiColors.ink, fontSize: 50, fontWeight: FontWeight.bold, height: 1.15),
        maxWidth: leftColWidth,
        maxLines: 2);

    _pill(canvas, 'Grade ${s.grade} — ${s.section}',
        const Offset(leftX, bodyTop + 145), color: ManaiColors.laurel);

    const lrnLabelY = bodyTop + 245;
    _text(canvas, 'LEARNER REFERENCE NUMBER', Offset(leftX, lrnLabelY),
        style: const TextStyle(
            color: ManaiColors.inkMuted,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4));
    _text(canvas, s.lrn, Offset(leftX, lrnLabelY + 30),
        style: const TextStyle(
            color: ManaiColors.blue,
            fontSize: 38,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace'));

    _text(
        canvas,
        'This card is scanned each morning and afternoon for attendance.',
        Offset(leftX, _cardH - 64),
        style: const TextStyle(color: ManaiColors.inkMuted, fontSize: 16),
        maxWidth: leftColWidth,
        maxLines: 2);

    // ---- QR panel ----
    final qrPanelRect =
        Rect.fromLTWH(qrPanelX, bodyTop - 10, qrPanelSize, qrPanelSize);
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrPanelRect, const Radius.circular(28)),
      Paint()..color = ManaiColors.surfaceTint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrPanelRect, const Radius.circular(28)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ManaiColors.border,
    );
    const qrInset = 32.0;
    canvas.save();
    canvas.translate(qrPanelRect.left + qrInset, qrPanelRect.top + qrInset);
    final qrPainter = QrPainter(
      data: s.qrData,
      version: QrVersions.auto,
      gapless: true,
      eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square, color: ManaiColors.blue),
      dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square, color: ManaiColors.ink),
    );
    final qrSize = qrPanelSize - qrInset * 2;
    qrPainter.paint(canvas, Size(qrSize, qrSize));
    canvas.restore();

    _text(canvas, 'Scan for attendance',
        Offset(qrPanelRect.left, qrPanelRect.bottom + 14),
        style: const TextStyle(
            color: ManaiColors.inkMuted,
            fontSize: 15,
            fontWeight: FontWeight.w600),
        maxWidth: qrPanelSize,
        align: TextAlign.center);

    // ---- Footer accent ----
    canvas.drawRect(Rect.fromLTWH(0, _cardH - 14, _cardW, 14),
        Paint()..color = ManaiColors.laurel);

    canvas.restore(); // remove clip

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = ManaiColors.blue.withValues(alpha: 0.18),
    );
  }

  static void _text(Canvas canvas, String text, Offset offset,
      {required TextStyle style,
      double? maxWidth,
      int maxLines = 1,
      TextAlign align = TextAlign.left}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: maxLines,
      ellipsis: '…',
    );
    painter.layout(maxWidth: maxWidth ?? _cardW);
    painter.paint(canvas, offset);
  }

  /// Draws a rounded, tinted "pill" containing [label] and returns nothing
  /// — sized to fit the text plus padding.
  static void _pill(Canvas canvas, String label, Offset offset,
      {required Color color}) {
    final painter = TextPainter(
      text: TextSpan(
          text: label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 26)),
      textDirection: TextDirection.ltr,
    )..layout();
    const hPad = 22.0, vPad = 12.0;
    final rect = Rect.fromLTWH(
        offset.dx, offset.dy, painter.width + hPad * 2, painter.height + vPad * 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(999)),
      Paint()..color = color.withValues(alpha: 0.12),
    );
    painter.paint(canvas, Offset(offset.dx + hPad, offset.dy + vPad));
  }

  /// Renders [students]' ID cards and opens the system share sheet so the
  /// teacher can save them (Photos/Files) or send them (USB, Bluetooth,
  /// messaging apps, etc.) — no internet involved.
  static Future<void> shareCards(List<Student> students,
      {String schoolName = 'Man-ai Elementary School'}) async {
    final dir = await getTemporaryDirectory();
    final files = <XFile>[];
    for (final s in students) {
      final bytes = await renderCard(s, schoolName: schoolName);
      final file = File('${dir.path}${Platform.pathSeparator}qr_id_${s.lrn}.png');
      await file.writeAsBytes(bytes, flush: true);
      files.add(XFile(file.path));
    }
    await SharePlus.instance.share(ShareParams(
      files: files,
      subject: files.length == 1
          ? '${students.first.fullName} — Student ID Card'
          : 'Student QR ID Cards',
    ));
  }
}
