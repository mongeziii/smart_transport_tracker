import 'package:intl/intl.dart';

class ChatFormatters {
  ChatFormatters._();

  static final _time = DateFormat.Hm();
  static final _date = DateFormat('d MMM');

  /// Returns "Just now" / "5 min ago" / "14:32" / "3 Mar" depending on
  /// how far in the past a message is.
  static String messageStamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 30) return 'Just now';
    if (diff.inMinutes < 1) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (_sameDay(dt, now)) return _time.format(dt);
    if (diff.inDays < 7) return '${DateFormat.E().format(dt)} ${_time.format(dt)}';
    return '${_date.format(dt)} ${_time.format(dt)}';
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
