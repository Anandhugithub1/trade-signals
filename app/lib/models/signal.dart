/// What the app says about one engine. Kept in one place so the feed, the
/// detail screen, Analytics and the guide cannot disagree with each other.
class Engine {
  final String name;
  final String style;

  /// Risk to reward, the target distance for every 1 risked.
  final String ratio;
  final String rules;
  final String about;

  const Engine(this.name, this.style, this.ratio, this.rules, this.about);

  String get title => style.isEmpty ? name : '$name: $style';
}

/// The live engines, keyed by the `strategy` tag the backend writes. Numbers
/// come from backend/generate_signals/{donchian,algo2,algo3,algo4}.py.
const engines = {
  'donchian': Engine(
    'Algo 1',
    'Breakout',
    '1:2',
    '4.5% stop, 9% target, 10 days at most',
    'Longs only. Buys when a 4-hour candle closes above the highest price of '
        'the last 55 candles while the long-term trend is up. A trade still '
        'down more than 1% after 24 hours is closed early.',
  ),
  'algo2': Engine(
    'Algo 2',
    'Range',
    '1:2',
    '4% stop, 8% target, 6 days at most',
    'Longs and shorts in sideways markets. Buys a bounce off the bottom of '
        'the 4-hour range and shorts a rejection at the top.',
  ),
  'algo3': Engine(
    'Algo 3',
    'Trend short',
    '1:2',
    '5% stop, 10% target, 10 days at most',
    'Shorts only. Sells when a coin that is already in a 4-hour downtrend '
        'breaks lower.',
  ),
  'algo4': Engine(
    'Algo 4',
    'Squeeze',
    '1:2.1',
    '3.5% stop, 7.5% target, 38 days at most',
    'Longs and shorts on 10 selected coins. Waits for a quiet 1-hour range, '
        'then follows the breakout in the direction of the 4-hour trend.',
  ),
};

const _retiredEngine = Engine(
  'Retired engine',
  '',
  '',
  'No longer produces signals',
  'This signal came from an engine that has since been switched off.',
);

Engine engineOf(String strategy) => engines[strategy] ?? _retiredEngine;

class TradeSignal {
  final String id;
  final String pair;
  final SignalDirection direction;
  final double entry;
  final double stopLoss;
  final double takeProfit;
  final int confidence;
  final DateTime timestamp;
  final DateTime? expiresAt;
  final SignalResult result;
  final double? closePrice;
  final double? latestPrice;  // updated every hour by check_signals
  final bool entryConfirmed;  // true once price has touched the limit entry

  /// Tag of the engine that produced this signal, a key of [engines].
  final String strategy;

  const TradeSignal({
    required this.id,
    required this.pair,
    required this.direction,
    required this.entry,
    required this.stopLoss,
    required this.takeProfit,
    required this.confidence,
    required this.timestamp,
    this.expiresAt,
    this.result = SignalResult.pending,
    this.closePrice,
    this.latestPrice,
    this.entryConfirmed = false,
    this.strategy = 'donchian',
  });

  factory TradeSignal.fromJson(Map<String, dynamic> j) {
    return TradeSignal(
      id: j['id'] as String,
      pair: j['pair'] as String,
      direction: j['direction'] == 'long' ? SignalDirection.long : SignalDirection.short,
      entry: (j['entry'] as num).toDouble(),
      stopLoss: (j['stop_loss'] as num).toDouble(),
      takeProfit: (j['take_profit'] as num).toDouble(),
      confidence: j['confidence'] as int,
      timestamp: DateTime.parse(j['timestamp'] as String),
      expiresAt: j['expires_at'] != null ? DateTime.parse(j['expires_at'] as String) : null,
      result: _resultFromString(j['result'] as String? ?? 'pending'),
      closePrice: j['close_price'] != null ? (j['close_price'] as num).toDouble() : null,
      latestPrice: j['latest_price'] != null ? (j['latest_price'] as num).toDouble() : null,
      entryConfirmed: j['entry_confirmed'] as bool? ?? false,
      strategy: (j['strategy'] as String?) ?? 'donchian',
    );
  }

  Engine get engine => engineOf(strategy);

  static SignalResult _resultFromString(String r) {
    switch (r) {
      case 'win':     return SignalResult.win;
      case 'loss':    return SignalResult.loss;
      case 'expired': return SignalResult.expired;
      default:        return SignalResult.pending;
    }
  }

  /// How the trade counts. The database marks everything that reached its time
  /// limit as expired, but a filled trade was closed there with a profit or a
  /// loss. Expired is what is left: never filled, or closing price unknown.
  SignalResult get outcome {
    final pnl = pnlPercent;
    if (result != SignalResult.expired || pnl == null) return result;
    return pnl > 0 ? SignalResult.win : SignalResult.loss;
  }

  bool get isPending => result == SignalResult.pending;
  bool get isWin => outcome == SignalResult.win;
  bool get isLoss => outcome == SignalResult.loss;
  bool get isExpired => outcome == SignalResult.expired;

  bool get hasExpiry => expiresAt != null;

  /// Human-readable countdown, e.g. "Expires in 2d 4h".
  String get expiryLabel {
    if (expiresAt == null) return '';
    final left = expiresAt!.difference(DateTime.now());
    if (left.isNegative) return 'Time limit reached';
    if (left.inHours < 1) return 'Expires in <1h';
    if (left.inHours < 24) return 'Expires in ${left.inHours}h';
    final days = left.inDays;
    final hours = left.inHours - days * 24;
    return hours > 0 ? 'Expires in ${days}d ${hours}h' : 'Expires in ${days}d';
  }

  // Reward side of "1:X"
  double get rrRatio {
    final risk = (entry - stopLoss).abs();
    if (risk == 0) return 0;
    return (takeProfit - entry).abs() / risk;
  }

  /// '1:2' or '1:2.1'
  String get rrLabel =>
      '1:${rrRatio.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}';

  // Profit/loss % vs entry when closed
  // Only valid if the order was filled and there is a recorded closePrice.
  // Expired unfilled orders do NOT carry profit or loss.
  double? get pnlPercent {
    if (!entryConfirmed || closePrice == null) return null;
    final diff = closePrice! - entry;
    final directedDiff = direction == SignalDirection.long ? diff : -diff;
    return (directedDiff / entry) * 100;
  }

  // Live unrealised P&L % using latest_price (pending signals only).
  // Only meaningful once the limit entry has actually been filled.
  double? get livePnlPercent {
    if (latestPrice == null || !isPending || !entryConfirmed) return null;
    final diff = latestPrice! - entry;
    final directedDiff = direction == SignalDirection.long ? diff : -diff;
    return (directedDiff / entry) * 100;
  }

  /// Price move in %, live while the trade is open and final once it closed.
  double? get movePercent => isPending ? livePnlPercent : pnlPercent;

  /// Realized result in R, where 1R is the distance from entry to stop. Uses
  /// the real close: Algo 1 can close a stalled trade at a fraction of 1R, so
  /// "every loss is -1R" overstates the losses.
  double? get rMultiple {
    final pct = pnlPercent;
    final riskPct = (entry - stopLoss).abs() / entry * 100;
    if (pct == null || riskPct == 0) return null;
    return pct / riskPct;
  }
}

enum SignalDirection { long, short }

enum SignalResult { pending, win, loss, expired }
