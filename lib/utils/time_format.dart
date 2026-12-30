import 'package:intl/intl.dart';

/// Formats a 24h "HH:mm:ss" (or "HH:mm") time string as e.g. "8:00 AM".
/// Returns '' for null/empty input.
String formatTime12h(String? time24) {
  if (time24 == null || time24.trim().isEmpty) return '';
  final parts = time24.split(':');
  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, hour, minute));
}
