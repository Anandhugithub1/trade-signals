import 'dart:collection';

import '../utils/format.dart';
import 'new_listing_short.dart';
import 'signal.dart';

/// Trades added up: how many ended how, and what they made.
class SignalStats {
  final int wins;
  final int losses;
  final int expired;
  final int pending;

  /// Sum of each closed trade's price move in %, which is the result of putting
  /// the same stake on every trade, without leverage or fees.
  final double totalPct;

  /// Sum of realized R over closed trades with a known close price.
  final double totalR;

  /// The R that the losing trades cost. Null where only the net R was stored.
  final double? lostR;

  const SignalStats({
    this.wins = 0,
    this.losses = 0,
    this.expired = 0,
    this.pending = 0,
    this.totalPct = 0,
    this.totalR = 0,
    this.lostR = 0,
  });

  SignalStats.trade(SignalResult outcome, double? pct, double? r)
      : this(
          wins: outcome == SignalResult.win ? 1 : 0,
          losses: outcome == SignalResult.loss ? 1 : 0,
          expired: outcome == SignalResult.expired ? 1 : 0,
          pending: outcome == SignalResult.pending ? 1 : 0,
          totalPct: pct ?? 0,
          totalR: r ?? 0,
          lostR: r != null && r < 0 ? -r : 0,
        );

  factory SignalStats.from(Iterable<TradeSignal> signals) =>
      totalOf(signals.map(signalEntry));

  factory SignalStats.fromJson(Map<String, dynamic> j) {
    num read(String key) => j[key] as num? ?? 0;
    return SignalStats(
      wins: read('wins').toInt(),
      losses: read('losses').toInt(),
      expired: read('expired').toInt(),
      totalPct: read('pnl').toDouble(),
      totalR: read('total_r').toDouble(),
      lostR: (j['lost_r'] as num?)?.toDouble(),
    );
  }

  SignalStats operator +(SignalStats o) => SignalStats(
        wins: wins + o.wins,
        losses: losses + o.losses,
        expired: expired + o.expired,
        pending: pending + o.pending,
        totalPct: totalPct + o.totalPct,
        totalR: totalR + o.totalR,
        lostR: lostR == null || o.lostR == null ? null : lostR! + o.lostR!,
      );

  int get closed => wins + losses;
  int get finished => closed + expired;
  int get total => finished + pending;

  double get winRate => closed == 0 ? 0 : wins / closed;
  double get averagePct => closed == 0 ? 0 : totalPct / closed;

  /// Winning R divided by losing R. Null before the first loss.
  double? get profitFactor {
    final lost = lostR;
    return lost == null || lost == 0 ? null : (totalR + lost) / lost;
  }

  // As text, with a dash while there is nothing to divide.
  String get winRateLabel => closed == 0 ? '-' : '${(winRate * 100).round()}%';
  String get profitFactorLabel => profitFactor?.toStringAsFixed(2) ?? '-';
}

/// One trade, or what the backend stored about a month: one entry per engine, or
/// a single one without a [strategy] where the month was not split.
typedef RecordEntry = ({String month, String? strategy, SignalStats stats});

// Which month a trade belongs to must match backend/monthly_summary/handler.py.
String _month(DateTime d) => '${d.toUtc().toIso8601String().substring(0, 7)}-01';

RecordEntry signalEntry(TradeSignal s) => (
      month: _month(s.timestamp),
      strategy: s.strategy,
      stats: SignalStats.trade(s.outcome, s.pnlPercent, s.rMultiple),
    );

RecordEntry shortEntry(NewListingShort s) => (
      month: _month(s.closedAt ?? s.timestamp),
      strategy: null,
      stats: SignalStats.trade(
          SignalResult.values.byName(s.result.name), s.pnlPct, null),
    );

/// The entries of one row of the monthly_summary table.
List<RecordEntry> storedEntries(Map<String, dynamic> row) {
  final month = row['month'] as String;
  final split = row['by_algo'] as Map<String, dynamic>?;
  return [
    if (split == null)
      (month: month, strategy: null, stats: SignalStats.fromJson(row))
    else
      for (final MapEntry(:key, :value) in split.entries)
        (month: month, strategy: key, stats: SignalStats.fromJson(value)),
  ];
}

/// Every result so far. A month counts from its single trades while they are all
/// there, so a new result shows at once. They are deleted after 90 days, and from
/// then on the month counts from what the backend stored about it.
List<RecordEntry> trackRecord(
    List<RecordEntry> stored, List<RecordEntry> trades) {
  final before = statsByMonth(stored);
  final now = statsByMonth(trades);
  bool complete(RecordEntry e) =>
      (now[e.month]?.finished ?? 0) >= (before[e.month]?.finished ?? 0);
  return [
    ...stored.where((e) => !complete(e)),
    ...trades.where((e) => complete(e) || e.stats.pending > 0),
  ];
}

SignalStats totalOf(Iterable<RecordEntry> record) =>
    record.fold(const SignalStats(), (sum, e) => sum + e.stats);

/// Newest month first.
Map<String, SignalStats> statsByMonth(Iterable<RecordEntry> record) {
  final months = SplayTreeMap<String, SignalStats>((a, b) => b.compareTo(a));
  for (final e in record) {
    months[e.month] = (months[e.month] ?? const SignalStats()) + e.stats;
  }
  return months;
}

/// Results per engine, the live ones first. Trades of engines that were switched
/// off share one last row, so the rows still add up to the total.
Map<Engine, SignalStats> statsByEngine(Iterable<RecordEntry> record) {
  final rows = {for (final e in engines.values) e: const SignalStats()};
  for (final e in record) {
    if (e.strategy == null) continue;
    final engine = engineOf(e.strategy!);
    rows[engine] = (rows[engine] ?? const SignalStats()) + e.stats;
  }
  return rows;
}

/// 'Since Jun 2026', or nothing without trades.
String recordPeriod(Iterable<RecordEntry> record) {
  final months = statsByMonth(record).keys;
  return months.isEmpty ? '' : 'Since ${fmtMonth(months.last)}';
}
