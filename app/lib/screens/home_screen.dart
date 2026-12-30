import 'package:flutter/material.dart';
import '../models/market_sentiment.dart';
import '../models/monthly_summary.dart';
import '../models/signal.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../utils/remote_data.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/engine_results.dart';
import '../widgets/error_view.dart';
import '../widgets/shimmer.dart';
import '../widgets/signal_card.dart';
import '../widgets/ui.dart';
import 'notification_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onViewAllSignals;

  const HomeScreen({super.key, required this.onViewAllSignals});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with RemoteData<HomeScreen, HomeData> {
  @override
  Future<HomeData> fetch() => SupabaseService.fetchHome();

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Scaffold(
      body: SafeArea(
        child: error != null
            ? ErrorView(error: error!, onRetry: refresh)
            : RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const _Header(),
                    const SizedBox(height: 16),
                    if (d == null)
                      for (final h in const [88.0, 250.0, 330.0, 190.0, 130.0])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ShimmerBox(height: h),
                        )
                    else
                      ..._content(d),
                  ],
                ),
              ),
      ),
    );
  }

  List<Widget> _content(HomeData d) {
    final open = d.signals.where((s) => s.isPending).toList();
    return [
      const DisclaimerBanner(),
      const SizedBox(height: 12),
      _Performance(d.record),
      if (d.record.any((e) => e.strategy != null)) ...[
        const SizedBox(height: 12),
        EngineComparison(record: d.record),
      ],
      if (d.sentiment != null) ...[
        const SizedBox(height: 12),
        _MarketTrend(d.sentiment!, open),
      ],
      const SizedBox(height: 24),
      SectionTitle('Recent signals', note: '${open.length} open'),
      const SizedBox(height: 8),
      if (d.signals.isEmpty)
        const AppCard(
          child: EmptyView(
            icon: Icons.candlestick_chart_outlined,
            title: 'No signals yet',
            subtitle: 'The engines check the market every hour.',
          ),
        )
      else ...[
        for (final (i, s) in d.signals.take(4).indexed)
          SignalCard(signal: s, compact: i > 0),
        TextButton(
          onPressed: widget.onViewAllSignals,
          child: const Text('View all signals'),
        ),
      ],
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset('assets/images/logo.png',
              width: 40, height: 40, excludeFromSemantics: true),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: PageTitle(
            'Zenviq',
            subtitle: 'Perpetual futures signals',
            trailing: IconButton(
              tooltip: 'Notification settings',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const NotificationSettingsScreen()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Performance extends StatelessWidget {
  final List<RecordEntry> record;

  const _Performance(this.record);

  @override
  Widget build(BuildContext context) {
    final stats = totalOf(record);
    // The first months were stored without R. Their trades still count as won
    // or lost, so say that the headline does not cover them.
    final months = statsByMonth(record);
    final withR = months.keys.where((m) => months[m]!.totalR != 0);
    final partial = withR.isNotEmpty && withR.last != months.keys.last;
    return PerformanceHero(
      title: 'Performance',
      period: recordPeriod(record),
      headline: fmtR(stats.totalR),
      caption: '1R is the amount risked on one trade.'
          '${partial ? ' R is recorded since ${fmtMonth(withR.last)}.' : ''}',
      wins: stats.wins,
      losses: stats.losses,
      extra: [('Open', '${stats.pending}'), ('Total', '${stats.total}')],
    );
  }
}

class _MarketTrend extends StatelessWidget {
  final MarketSentiment sentiment;
  final List<TradeSignal> open;

  const _MarketTrend(this.sentiment, this.open);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = TextStyle(color: c.t2, fontSize: 12, height: 1.45);
    final longs = open.where((s) => s.direction == SignalDirection.long).length;
    final parts = [
      ('Up', sentiment.bullishPct, c.long),
      ('Flat', sentiment.neutralPct, c.t3),
      ('Down', sentiment.bearishPct, c.short),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('Market trend', note: fmtDay(sentiment.date)),
          const SizedBox(height: 2),
          Text('Tracked coins by 4-hour trend', style: small),
          const SizedBox(height: 12),
          SplitBar([for (final (_, pct, color) in parts) (pct, color)]),
          const SizedBox(height: 12),
          StatRow([
            for (final (label, pct, color) in parts) (label, '$pct%', color),
          ]),
          const SizedBox(height: 12),
          Text('Open signals: $longs long, ${open.length - longs} short',
              style: small),
          if (sentiment.fearGreed != null)
            Text('Fear & Greed index: ${sentiment.fearGreed}', style: small),
        ],
      ),
    );
  }
}
