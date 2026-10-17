import 'package:intl/intl.dart';

class DateFormatter {
  static String getFormattedDateTime() {
    final now = DateTime.now();
    final formatter = DateFormat('yyyyMMdd_HHmmss');
    return formatter.format(now);
  }

  static String getDisplayDateTime() {
    final now = DateTime.now();
    final formatter = DateFormat('MMM dd, yyyy - hh:mm a');
    return formatter.format(now);
  }
}
