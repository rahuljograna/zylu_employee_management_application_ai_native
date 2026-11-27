import 'package:intl/intl.dart';

/// Initials used by the avatar, e.g. "Ananya Sharma" -> "AS".
String employeeInitials(String firstName, String lastName) {
  final first = firstName.trim();
  final last = lastName.trim();
  final initials = [
    if (first.isNotEmpty) first[0],
    if (last.isNotEmpty) last[0],
  ].join();
  return initials.isEmpty ? '?' : initials.toUpperCase();
}

String formatDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

/// Human-friendly tenure: months below one year, otherwise one decimal year.
String formatTenure(double years) {
  if (years < 1) {
    final months = (years * 12).round();
    return months <= 0 ? '< 1 mo' : '$months mo';
  }
  return '${years.toStringAsFixed(1)} yrs';
}

String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
