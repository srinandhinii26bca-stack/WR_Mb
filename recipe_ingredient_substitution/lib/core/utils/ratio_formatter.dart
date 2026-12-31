import 'package:intl/intl.dart';

abstract final class RatioFormatter {
  static final DateFormat _shortDate = DateFormat('MMM d, h:mm a');
  static final DateFormat _fullDate = DateFormat('MMMM d, y • h:mm a');

  static String formatTimestamp(DateTime dateTime) =>
      _shortDate.format(dateTime.toLocal());

  static String formatFullDateTime(DateTime dateTime) =>
      _fullDate.format(dateTime.toLocal());

  static String summarizeUnit(String unit, String ratio) => '$unit → $ratio';
}
