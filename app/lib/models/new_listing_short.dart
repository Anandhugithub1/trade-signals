// Model for a "short newly-listed coin" signal produced by the
// short-new-listings algo ("short new listings/src"). Backed by the
// `new_listing_shorts` Supabase table. Replaces StockSignal as the app's
// 4th tab. This is a plain perp SHORT (no options complexity), so P&L is
// a direct % move, not a delta approximation.

enum ShortResult { pending, win, loss, expired }

class NewListingShort {
  final String id;
  final String symbol;
  final DateTime listingDate;
  final double? daysSinceListing;

  final double entry;
  final double stopPrice;  // +30% adverse -> stopped out
  final double lockPrice;  // -50% favourable -> profit locked in early

  final ShortResult result;
  final double? pnlPct;
  final String? exitReason; // STOP | LOCK | TIME
  final double? exitPrice;
  final double? latestPrice;

  final DateTime timestamp;
  final DateTime? expiresAt;
  final DateTime? closedAt;
  final String? note;

  const NewListingShort({
    required this.id,
    required this.symbol,
    required this.listingDate,
    this.daysSinceListing,
    required this.entry,
    required this.stopPrice,
    required this.lockPrice,
    this.result = ShortResult.pending,
    this.pnlPct,
    this.exitReason,
    this.exitPrice,
    this.latestPrice,
    required this.timestamp,
    this.expiresAt,
    this.closedAt,
    this.note,
  });

  factory NewListingShort.fromJson(Map<String, dynamic> j) {
    return NewListingShort(
      id: j['id'] as String,
      symbol: (j['symbol'] as String?) ?? '',
      listingDate: _parseTime(j['listing_date']) ?? DateTime.now(),
      daysSinceListing: _num(j['days_since_listing']),
      entry: _num(j['entry']) ?? 0,
      stopPrice: _num(j['stop_price']) ?? 0,
      lockPrice: _num(j['lock_price']) ?? 0,
      result: _resultFromString(j['result'] as String? ?? 'pending'),
      pnlPct: _num(j['pnl_pct']),
      exitReason: j['exit_reason'] as String?,
      exitPrice: _num(j['exit_price']),
      latestPrice: _num(j['latest_price']),
      timestamp: _parseTime(j['timestamp']) ?? DateTime.now(),
      expiresAt: _parseTime(j['expires_at']),
      closedAt: _parseTime(j['closed_at']),
      note: j['note'] as String?,
    );
  }

  static double? _num(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static DateTime? _parseTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString())?.toLocal();
  }

  static ShortResult _resultFromString(String r) {
    switch (r) {
      case 'win':
        return ShortResult.win;
      case 'loss':
        return ShortResult.loss;
      case 'expired':
        return ShortResult.expired;
      default:
        return ShortResult.pending;
    }
  }

  bool get isPending => result == ShortResult.pending;
  bool get isWin => result == ShortResult.win;
  bool get isLoss => result == ShortResult.loss;

  String get assetLabel => symbol.replaceAll('USDT', '');

  /// Price move in our favour, in %: live while open, final once closed.
  double? get movePercent {
    if (!isPending) return pnlPct;
    if (latestPrice == null || entry == 0) return null;
    return (entry - latestPrice!) / entry * 100;
  }

  String get expiryLabel {
    if (expiresAt == null) return '';
    final left = expiresAt!.difference(DateTime.now());
    if (left.isNegative) return 'Time limit reached';
    if (left.inHours < 1) return 'Exits in <1h';
    if (left.inHours < 24) return 'Exits in ${left.inHours}h';
    return 'Exits in ${left.inDays}d';
  }

  String get exitReasonLabel => switch (exitReason) {
        'STOP' => 'Stop-loss hit',
        'LOCK' => 'Profit locked early',
        'TIME' => 'Closed at time limit',
        _ => switch (result) {
            ShortResult.pending => 'Active',
            ShortResult.win => 'Won',
            ShortResult.loss => 'Lost',
            ShortResult.expired => 'Expired',
          },
      };
}
