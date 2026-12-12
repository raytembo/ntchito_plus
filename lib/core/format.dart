import 'package:intl/intl.dart';

/// Display formatting for money. The app never does arithmetic on money;
/// the server sends every total, tax and balance.
class Money {
  Money._();

  static final _whole = NumberFormat('#,##0');
  static final _cents = NumberFormat('#,##0.00');
  static final _one = NumberFormat('#,##0.0');

  /// "MWK 2,400,000" for whole amounts, "MWK 1,250.50" otherwise.
  static String format(num value, String currency) {
    final isWhole = value.toStringAsFixed(2).endsWith('.00');
    return '$currency ${isWhole ? _whole.format(value) : _cents.format(value)}';
  }

  /// "MWK 48.2M". For stat cards. Scaling here is only for display.
  static String compact(num value, String currency) {
    final abs = value.abs();
    if (abs >= 1e9) return '$currency ${_one.format(value / 1e9)}B';
    if (abs >= 1e6) return '$currency ${_one.format(value / 1e6)}M';
    if (abs >= 1e3) return '$currency ${_one.format(value / 1e3)}K';
    return format(value, currency);
  }
}

/// Date helpers for the API's "2026-12-31" dates and RFC 3339 timestamps.
class Dates {
  Dates._();

  static final _day = DateFormat('d MMM y');
  static final _stamp = DateFormat('d MMM y, HH:mm');
  static final _api = DateFormat('yyyy-MM-dd');

  /// "2026-12-31" -> DateTime at local midnight.
  static DateTime parseDate(String value) => DateTime.parse(value);

  /// "2026-12-31" -> "31 Dec 2026".
  static String formatDate(String value) => _day.format(parseDate(value));

  /// "2026-12-31T14:30:00Z" -> "31 Dec 2026, 16:30" in the phone's time zone.
  static String formatTimestamp(String value) =>
      _stamp.format(DateTime.parse(value).toLocal());

  /// DateTime -> "2026-12-31" for request bodies.
  static String toApiDate(DateTime value) => _api.format(value);

  /// DateTime -> RFC 3339 in UTC for request bodies.
  static String toApiTimestamp(DateTime value) =>
      value.toUtc().toIso8601String();
}
