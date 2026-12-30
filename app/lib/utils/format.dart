import 'dart:math' as math;

/// Price with at least 4 significant digits, so a $0.046 coin keeps a visible
/// gap between entry and stop, and a $0.00001 coin does not print as $0.0000.
String fmtPrice(double v) {
  final decimals = v >= 1000
      ? 2
      : v >= 1
          ? 3
          : v <= 0
              ? 4
              : math.max(4, 3 - (math.log(v) / math.ln10).floor());
  return '\$${v.toStringAsFixed(decimals)}';
}

/// '+1.2', '-1.2' or '0.0'. The sign follows the rounded value, so a tiny loss
/// never shows as '-0.0'. [prefix] goes after the sign: '-$1.20'.
String fmtSigned(double v, int decimals, {String prefix = ''}) {
  final digits = v.abs().toStringAsFixed(decimals);
  final sign = double.parse(digits) == 0 ? '' : (v < 0 ? '-' : '+');
  return '$sign$prefix$digits';
}

String fmtPct(double v, [int decimals = 2]) => '${fmtSigned(v, decimals)}%';
String fmtUsd(double v) => fmtSigned(v, 2, prefix: '\$');
String fmtR(double v) => '${fmtSigned(v, 1)}R';

String timeAgo(DateTime dt) {
  final d = DateTime.now().difference(dt);
  // Also covers a phone clock that runs behind the server.
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 30) return '${d.inDays}d ago';
  return '${(d.inDays / 30).floor()}mo ago';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// '5 Oct', in the phone's time zone.
String fmtDay(DateTime utcOrLocal) {
  final d = utcOrLocal.toLocal();
  return '${d.day} ${_months[d.month - 1]}';
}

/// '5 Oct, 3:27 AM', in the phone's time zone.
String fmtDateTime(DateTime utcOrLocal) {
  final d = utcOrLocal.toLocal();
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${fmtDay(d)}, $h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

/// 'Dec 2026' from the database's '2026-12-01'. Anything else is returned as is.
String fmtMonth(String isoMonth) {
  final parts = isoMonth.split('-');
  final m = parts.length < 2 ? null : int.tryParse(parts[1]);
  if (m == null || m < 1 || m > 12) return isoMonth;
  return '${_months[m - 1]} ${parts[0]}';
}
