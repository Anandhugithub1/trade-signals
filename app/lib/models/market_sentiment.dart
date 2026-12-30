/// One row a day from generate_signals: how many tracked coins trend up, flat or
/// down on the 4-hour chart, plus the public Fear & Greed index.
class MarketSentiment {
  final DateTime date;
  final int bullishPct;
  final int neutralPct;
  final int bearishPct;
  final int? fearGreedValue;
  final String? fearGreedLabel;

  const MarketSentiment({
    required this.date,
    required this.bullishPct,
    required this.neutralPct,
    required this.bearishPct,
    this.fearGreedValue,
    this.fearGreedLabel,
  });

  factory MarketSentiment.fromJson(Map<String, dynamic> j) {
    return MarketSentiment(
      date: DateTime.parse(j['date'] as String),
      bullishPct: j['bullish_pct'] as int,
      neutralPct: j['neutral_pct'] as int,
      bearishPct: j['bearish_pct'] as int,
      fearGreedValue: j['fear_greed_value'] as int?,
      fearGreedLabel: j['fear_greed_label'] as String?,
    );
  }

  /// '12, extreme fear'. The backend writes the label as 'Extreme Fear (12)'.
  String? get fearGreed {
    if (fearGreedValue == null) return null;
    final mood =
        (fearGreedLabel ?? '').replaceFirst(RegExp(r'\s*\(\d+\).*$'), '');
    return mood.isEmpty ? '$fearGreedValue' : '$fearGreedValue, ${mood.toLowerCase()}';
  }
}
