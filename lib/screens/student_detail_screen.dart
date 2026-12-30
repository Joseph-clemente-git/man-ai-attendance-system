import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/student.dart';
import '../services/qr_card_service.dart';
import '../theme.dart';

/// Shows a student's QR code on screen (usable directly for scanning if the
/// printed card is lost) and lets the teacher preview and share/save a
/// designed ID card image.
class StudentDetailScreen extends StatelessWidget {
  final Student student;
  const StudentDetailScreen({super.key, required this.student});

  Future<void> _previewAndShare(BuildContext context) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
    Uint8List bytes;
    try {
      bytes = await QrCardService.renderCard(student);
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not generate the ID card: $e'),
        backgroundColor: ManaiColors.flameRed,
      ));
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context).pop();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _CardPreviewDialog(student: student, bytes: bytes),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(student.fullName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      student.fullName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(
                              color: ManaiColors.blue,
                              fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text('Grade ${student.grade} — ${student.section}',
                        style: const TextStyle(color: ManaiColors.inkMuted)),
                    Text('LRN: ${student.lrn}',
                        style: const TextStyle(color: ManaiColors.inkMuted)),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: ManaiColors.border),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: QrImageView(
                        data: student.qrData,
                        size: 220,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'This screen can be scanned directly if the card is '
                      'lost.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 12.5, color: ManaiColors.inkMuted),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _previewAndShare(context),
                      icon: const Icon(Icons.badge_outlined),
                      label: const Text('Preview & Share ID Card'),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Generates a designed ID card image you can save to '
                      'this device or send (USB, Bluetooth, messaging apps).',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 12.5, color: ManaiColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardPreviewDialog extends StatelessWidget {
  final Student student;
  final Uint8List bytes;
  const _CardPreviewDialog({required this.student, required this.bytes});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(bytes),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Close'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => QrCardService.shareCards([student]),
                style: FilledButton.styleFrom(minimumSize: const Size(170, 48)),
                icon: const Icon(Icons.ios_share),
                label: const Text('Share / Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
