import 'package:intl/intl.dart';

/// Convenience formatting helpers used throughout the UI layer so date
/// formatting logic is not duplicated across widgets.
extension DateFormatting on DateTime {
  String toDisplayDate() => DateFormat('MMM d, yyyy').format(this);

  String toDisplayDateShort() => DateFormat('MMM d').format(this);

  String toDisplayDateTime() => DateFormat('MMM d, yyyy • h:mm a').format(this);
}

extension NullableDateFormatting on DateTime? {
  String toDisplayDateOrDash() {
    final DateTime? value = this;
    if (value == null) return '—';
    return value.toDisplayDate();
  }
}
