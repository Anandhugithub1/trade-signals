// The numbers the screens show: formatting, R, dollars and per-engine totals.
import 'package:flutter_test/flutter_test.dart';
import 'package:zenviq/models/market_sentiment.dart';
import 'package:zenviq/models/monthly_summary.dart';
import 'package:zenviq/models/new_listing_short.dart';
import 'package:zenviq/models/signal.dart';
import 'package:zenviq/theme/app_colors.dart';
import 'package:zenviq/utils/format.dart';

TradeSignal _closed(SignalResult result, double? close,
        {String strategy = 'donchian',
        bool long = true,
        bool filled = true,
        int month = 12}) =>
    TradeSignal(
      id: 'x',
      pair: 'BTCUSDT',
      direction: long ? SignalDirection.long : SignalDirection.short,
      entry: 100,
      stopLoss: long ? 95 : 105,
      takeProfit: long ? 110 : 90,
      confidence: 80,
      timestamp: DateTime.utc(2026, month, 15),
      result: result,
      closePrice: close,
      entryConfirmed: filled,
      strategy: strategy,
    );

void main() {
  test('prices keep enough digits to tell entry and stop apart', () {
    expect(fmtPrice(81104.4), r'$81104.40');
    expect(fmtPrice(4.691), r'$4.691');
    expect(fmtPrice(0.04611), r'$0.04611');
    expect(fmtPrice(0.00001234), r'$0.00001234');
    expect(fmtPrice(0), r'$0.0000');
  });

  test('the sign follows the rounded value and sits before the dollar', () {
    expect(fmtUsd(-13.891), r'-$13.89');
    expect(fmtUsd(114.75), r'+$114.75');
    expect(fmtPct(-0.004), '0.00%');
    expect(fmtR(-0.04), '0.0R');
  });

  test('months read as words, and anything odd is left alone', () {
    expect(fmtMonth('2026-12-01'), 'Dec 2026');
    expect(fmtMonth('2026-13'), '2026-13');
    expect(fmtMonth(''), '');
  });

  test('R uses the real close, so a stalled trade is not a full loss', () {
    expect(_closed(SignalResult.win, 110).rMultiple, closeTo(2, 1e-9));
    expect(_closed(SignalResult.loss, 95).rMultiple, closeTo(-1, 1e-9));
    expect(_closed(SignalResult.loss, 98).rMultiple, closeTo(-0.4, 1e-9));
    expect(_closed(SignalResult.win, 90, long: false).rMultiple, closeTo(2, 1e-9));
  });

  test('a trade closed at its time limit counts by its profit', () {
    const expired = SignalResult.expired;
    final won = _closed(expired, 106);
    final lost = _closed(expired, 99);
    final neverFilled = _closed(expired, null, filled: false);
    final unknownClose = _closed(expired, null);

    expect(won.outcome, SignalResult.win);
    expect(_closed(expired, 94, long: false).outcome, SignalResult.win);
    expect(lost.outcome, SignalResult.loss);
    expect(neverFilled.outcome, expired);
    expect(unknownClose.outcome, expired);

    final s = SignalStats.from([won, lost, neverFilled, unknownClose]);
    expect((s.wins, s.losses, s.expired), (1, 1, 2));
    expect(s.totalPct, closeTo(5, 1e-9)); // +6 -1
  });

  test('risk to reward reads as a ratio', () {
    expect(_closed(SignalResult.win, 110).rrLabel, '1:2');
    final squeeze = TradeSignal(
      id: 'x',
      pair: 'BTCUSDT',
      direction: SignalDirection.long,
      entry: 100,
      stopLoss: 96.5,
      takeProfit: 107.5,
      confidence: 80,
      timestamp: DateTime(2026, 12, 1),
    );
    expect(squeeze.rrLabel, '1:2.1');
  });

  test('the colour follows the number as printed', () {
    const c = AppColors.dark;
    expect(c.forResult('+1.2%'), c.long);
    expect(c.forResult(r'-$13.89'), c.short);
    expect(c.forResult(fmtR(-0.04)), c.t1); // printed as 0.0R
    expect(c.forResult('-'), c.t1); // no value
    expect(c.forResult('12 / 28'), c.t1);
  });

  test('engine rows add up to the total, retired engines included', () {
    final signals = [
      _closed(SignalResult.win, 110),
      _closed(SignalResult.loss, 98),
      _closed(SignalResult.loss, 105, strategy: 'algo3', long: false),
      _closed(SignalResult.loss, 95, strategy: 'mean_reversion'),
    ];
    final total = SignalStats.from(signals);
    final rows = statsByEngine(signals.map(signalEntry));

    expect(rows.keys.map((e) => e.name),
        ['Algo 1', 'Algo 2', 'Algo 3', 'Algo 4', 'Retired engine']);
    expect(rows.values.fold(0.0, (sum, s) => sum + s.totalR),
        closeTo(total.totalR, 1e-9));
    expect(total.totalR, closeTo(-0.4, 1e-9)); // +2 -0.4 -1 -1
    expect(total.totalPct, closeTo(-2, 1e-9)); // +10 -2 -5 -5
    expect(total.profitFactor, closeTo(2 / 2.4, 1e-9));

    expect(statsByEngine([signalEntry(signals.first)]).keys.map((e) => e.name),
        isNot(contains('Retired engine')));
  });

  // Trades are deleted after 90 days. Their statistics must not go with them.
  group('track record', () {
    // Rows as backend/monthly_summary writes them. July is from before the split
    // per algo.
    final july = storedEntries({
      'month': '2026-07-01', 'trades': 80, 'wins': 27, 'losses': 52, //
      'expired': 1, 'pnl': 4.06, 'total_r': 0, 'by_algo': null,
    });
    final november = storedEntries({
      'month': '2026-11-01', 'trades': 5, 'wins': 2, 'losses': 2, //
      'expired': 1, 'pnl': 13, 'total_r': 2.6,
      'by_algo': {
        'donchian': {
          'trades': 3, 'wins': 1, 'losses': 1, 'expired': 1, //
          'pnl': 8, 'total_r': 1.6, 'lost_r': 0.4,
        },
        'algo3': {
          'trades': 2, 'wins': 1, 'losses': 1, 'expired': 0, //
          'pnl': 5, 'total_r': 1, 'lost_r': 1,
        },
      },
    });
    final stored = [...july, ...november];
    final trades = [
      _closed(SignalResult.win, 110, month: 11),
      _closed(SignalResult.loss, 98, month: 11),
      _closed(SignalResult.expired, null, filled: false, month: 11),
      _closed(SignalResult.win, 90, strategy: 'algo3', long: false, month: 11),
      _closed(SignalResult.loss, 105, strategy: 'algo3', long: false, month: 11),
    ].map(signalEntry).toList();

    Object printed(SignalStats s) => (
          s.total, s.wins, s.losses, s.expired, s.winRateLabel, //
          s.profitFactorLabel, fmtR(s.totalR), fmtUsd(s.totalPct),
        );
    List<Object> statistics(List<RecordEntry> record) => [
          recordPeriod(record),
          printed(totalOf(record)),
          for (final MapEntry(:key, :value) in statsByEngine(record).entries)
            (key.name, printed(value)),
          for (final MapEntry(:key, :value) in statsByMonth(record).entries)
            (key, printed(value)),
        ];

    test('no number changes when trades are deleted', () {
      final all = statistics(trackRecord(stored, trades));
      expect(statistics(trackRecord(stored, trades.sublist(2))), all);
      expect(statistics(trackRecord(stored, [])), all);

      expect(all, contains('Since Jul 2026'));
      expect(all, contains((85, 29, 54, 2, '35%', '-', '+2.6R', r'+$17.06')));
      expect(all, contains(('Algo 1', (3, 1, 1, 1, '50%', '5.00', '+1.6R', r'+$8.00'))));
      expect(all, contains(('Algo 3', (2, 1, 1, 0, '50%', '2.00', '+1.0R', r'+$5.00'))));
    });

    test('a new result counts before the daily job has stored it', () {
      final fresh = signalEntry(_closed(SignalResult.win, 110, month: 11));
      final record = trackRecord(stored, [...trades, fresh]);
      expect(totalOf(record).wins, 30);
      expect(statsByEngine(record)[engines['donchian']]!.wins, 2);
    });

    test('open trades count next to a stored month', () {
      final open = signalEntry(_closed(SignalResult.pending, null, month: 11));
      final s = totalOf(trackRecord(stored, [open]));
      expect((s.pending, s.finished, s.total), (1, 85, 86));
    });

    test('before the first stored month the trades count alone', () {
      final record = trackRecord([], trades);
      expect((totalOf(record).wins, recordPeriod(record)), (2, 'Since Nov 2026'));
      expect(recordPeriod(trackRecord([], [])), '');
    });
  });

  test('Fear & Greed reads as a value and a mood', () {
    String? text(int? value, String? label) => MarketSentiment(
          date: DateTime(2026),
          bullishPct: 0,
          neutralPct: 0,
          bearishPct: 0,
          fearGreedValue: value,
          fearGreedLabel: label,
        ).fearGreed;
    expect(text(12, 'Extreme Fear (12)'), '12, extreme fear');
    expect(text(62, 'Greed'), '62, greed');
    expect(text(50, null), '50');
    expect(text(null, null), isNull);
  });

  test('an open short shows its live move, a closed one its result', () {
    NewListingShort short(String result, double? pnl) => NewListingShort.fromJson({
          'id': 'x',
          'symbol': 'DOSUSDT',
          'entry': 0.2,
          'latest_price': 0.15,
          'result': result,
          'pnl_pct': pnl,
        });
    expect(short('pending', null).movePercent, closeTo(25, 1e-9));
    expect(short('loss', -30).movePercent, -30);
  });
}
