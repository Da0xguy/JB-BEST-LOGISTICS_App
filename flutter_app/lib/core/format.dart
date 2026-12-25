import 'package:intl/intl.dart';

import 'business.dart';

/// Server times are instants; everything is shown in Atlanta time.
abstract final class Fmt {
  static String money(num value) =>
      NumberFormat.currency(symbol: r'$').format(value);

  static String day(DateTime? wall) =>
      wall == null ? '' : DateFormat('EEE, MMM d').format(wall);

  static String fullDate(DateTime? wall) =>
      wall == null ? '' : DateFormat('MMM d, yyyy').format(wall);

  static String dateTime(DateTime? instant) => instant == null
      ? ''
      : DateFormat('MMM d, h:mm a').format(AtlantaTime.fromInstant(instant));

  static String window(DateTime? start, DateTime? end) {
    if (start == null) return 'Not scheduled';
    final from = AtlantaTime.fromInstant(start);
    final time = DateFormat('h:mm a');
    final until =
        end == null ? '' : ' – ${time.format(AtlantaTime.fromInstant(end))}';
    return '${day(from)}, ${time.format(from)}$until';
  }

  static String ago(DateTime? instant) {
    if (instant == null) return '';
    final gap = DateTime.now().difference(instant);
    if (gap.inMinutes < 1) return 'Just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
    if (gap.inHours < 24) return '${gap.inHours} hr ago';
    if (gap.inDays < 7) return '${gap.inDays}d ago';
    return dateTime(instant);
  }

  /// `yyyy-MM-dd`, as the API expects.
  static String isoDay(DateTime wall) => DateFormat('yyyy-MM-dd').format(wall);

  static String capital(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  /// Splits a long tracking number into readable groups.
  static String tracking(String id) => id.length != 20
      ? id
      : [for (var i = 0; i < 20; i += 5) id.substring(i, i + 5)].join(' ');
}
