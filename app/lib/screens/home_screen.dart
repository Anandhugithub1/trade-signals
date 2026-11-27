import '../models/monthly_summary.dart';
import 'package:flutter/material.dart';
import '../models/signal.dart';
import '../models/market_sentiment.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../widgets/signal_card.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/error_view.dart';
import '../widgets/shimmer.dart';
import 'notification_settings_screen.dart';
import 'signal_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onViewAllSignals;

  const HomeScreen({super.key, this.onViewAllSignals});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<({List<TradeSignal> signals, MarketSentiment? sentiment, List<MonthlySummaryRow> summaries})> _future;

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.fetchAll();
  }

  void _refresh() => setState(() => _future = SupabaseService.fetchAll());

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: FutureBuilder(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const _LoadingBody();
            }
            if (snap.hasError) {
              return ErrorView(error: snap.error!, onRetry: _refresh);
            }
            final data = snap.data!;
            final signals = data.signals;
            final sentiment = data.sentiment ?? MarketSentiment.placeholder;
            final stats = data.summaries.isNotEmpty
                ? SignalStats.fromMonthlySummaries(data.summaries, signals)
                : SignalStats.from(signals);
            final active = signals.where((s) => s.isPending).toList();
            final feed = signals;

            return RefreshIndicator(
              onRefresh: () async => _refresh(),
              color: c.accent,
              backgroundColor: c.card,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                children: [
                  const SizedBox(height: 16),
                  _Header(),
                  const SizedBox(height: 12),
                  const FadeIn(child: DisclaimerBanner()),
                  const SizedBox(height: 12),
                  FadeIn(delayMs: 40, child: _HeroPerformanceCard(stats: stats)),
                  const SizedBox(height: 12),
                  if (feed.isNotEmpty) ...[
                    FadeIn(delayMs: 80, child: _FeaturedCard(signal: feed.first)),
                    const SizedBox(height: 18),
                  ],
                  _SectionHeader(
                    title: 'Recent Signals',
                    tag: '${active.length} active',
                  ),
                  const SizedBox(height: 10),
                  if (feed.isEmpty)
                    const _EmptyFeed()
                  else ...[
                    ...feed.take(4).toList().asMap().entries.map((e) => FadeIn(
                          delayMs: 120 + e.key * 45,
                          child: SignalCard(signal: e.value, compact: true),
                        )),
                    const SizedBox(height: 8),
                    if (widget.onViewAllSignals != null)
                      _ViewAllBtn(onPressed: widget.onViewAllSignals!),
                  ],
                  const SizedBox(height: 18),
                  FadeIn(delayMs: 180, child: _EngineComparisonCard(signals: signals)),
                  const SizedBox(height: 12),
                  FadeIn(delayMs: 210, child: _SentimentCard(sentiment: sentiment)),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 16),
        _Header(),
        const SizedBox(height: 14),
        ...[36.0, 110.0, 145.0, 68.0, 68.0, 68.0].map((h) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ShimmerBox(height: h),
            )),
      ],
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FadeIn(
      delayMs: 220,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.accentBg,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.radar_rounded, color: c.accent, size: 26),
            ),
            const SizedBox(height: 14),
            Text('Scanning the market',
                style: TextStyle(
                    color: c.t1, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'No signals right now. Engines scan 1h and 4h candles for confirmed setups.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.t2, fontSize: 12, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}


class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Zenviq',
                  style: TextStyle(
                    color: c.t1,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '$greeting · Perpetual Futures',
              style: TextStyle(color: c.t3, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: c.border),
          ),
          child: IconButton(
            tooltip: 'Notification settings',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: Icon(Icons.notifications_none_rounded, color: c.gold, size: 20),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Compact Cinema Dark hero performance card
class _HeroPerformanceCard extends StatelessWidget {
  final SignalStats stats;

  const _HeroPerformanceCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final winPct = stats.winRate;
    final totalR = stats.totalR;
    final positive = totalR >= 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: c.heroGradient,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.heroBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PERFORMANCE · 1Y',
                style: TextStyle(
                  color: c.heroLabel,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.gold.withValues(alpha: 0.35)),
                ),
                child: Text(
                  '${(winPct * 100).toStringAsFixed(0)}% win rate',
                  style: TextStyle(
                    color: c.isDark ? c.gold : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${positive ? '+' : ''}${totalR.toStringAsFixed(1)}R',
                style: TextStyle(
                  color: positive ? c.heroProfit : c.heroLoss,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.4,
                  height: 1.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${stats.wins}W · ${stats.losses}L',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${stats.pending} active · ${stats.total} total',
                    style: TextStyle(
                      color: c.heroLabel,
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SentimentCard extends StatelessWidget {
  final MarketSentiment sentiment;

  const _SentimentCard({required this.sentiment});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isPlaceholder = sentiment.id == 'placeholder';
    final dominantColor = sentiment.dominant == 'bullish'
        ? c.long
        : sentiment.dominant == 'bearish'
            ? c.short
            : c.gold;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MARKET SENTIMENT',
                style: TextStyle(
                  color: c.t3,
                  fontSize: 11,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  if (!isPlaceholder && sentiment.fearGreedValue != null) ...[
                    Text(
                      'F&G ${sentiment.fearGreedValue}',
                      style: TextStyle(color: c.t2, fontSize: 11),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: dominantColor, shape: BoxShape.circle),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _SentPill(label: 'Bullish', pct: sentiment.bullishPct, color: c.long,
                  active: sentiment.dominant == 'bullish'),
              const SizedBox(width: 8),
              _SentPill(label: 'Neutral', pct: sentiment.neutralPct, color: c.gold,
                  active: sentiment.dominant == 'neutral'),
              const SizedBox(width: 8),
              _SentPill(label: 'Bearish', pct: sentiment.bearishPct, color: c.short,
                  active: sentiment.dominant == 'bearish'),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                Flexible(flex: sentiment.bullishPct.clamp(1, 100),
                    child: Container(height: 6, color: c.long)),
                Flexible(flex: sentiment.neutralPct.clamp(1, 100),
                    child: Container(height: 6, color: c.gold)),
                Flexible(flex: sentiment.bearishPct.clamp(1, 100),
                    child: Container(height: 6, color: c.short)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isPlaceholder
                ? 'Run generate_signals to update sentiment'
                : '${sentiment.activeLongs} active longs  ·  ${sentiment.activeShorts} shorts',
            style: TextStyle(color: c.t2, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SentPill extends StatelessWidget {
  final String label;
  final int pct;
  final Color color;
  final bool active;

  const _SentPill({required this.label, required this.pct, required this.color, required this.active});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.1) : c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? color.withValues(alpha: 0.4) : c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$pct%',
              style: TextStyle(
                color: active ? color : c.t2,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? color.withValues(alpha: 0.7) : c.t3,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Simple, chart-free per-engine comparison — donchian vs mean_reversion.
// Deliberately just stat tiles (no equity-curve chart, unlike the
// dashboard's fuller version): this app has no charting library, and the
// ask was for something lightweight, not a second analytics page.
class _EngineComparisonCard extends StatelessWidget {
  final List<TradeSignal> signals;

  const _EngineComparisonCard({required this.signals});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final algo1 = SignalStats.forStrategy(signals, 'donchian');
    final algo2 = SignalStats.forStrategy(signals, 'algo2');
    final algo3 = SignalStats.forStrategy(signals, 'algo3');
    final algo4 = SignalStats.forStrategy(signals, 'algo4');

    if (algo1.total == 0 && algo2.total == 0 && algo3.total == 0 && algo4.total == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ENGINES',
            style: TextStyle(
              color: c.t3,
              fontSize: 11,
              letterSpacing: 0.9,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _EngineStatBlock(
                  label: 'Algo 1 (1:3)',
                  color: c.long,
                  stats: algo1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EngineStatBlock(
                  label: 'Algo 2 (1:2)',
                  color: c.accent,
                  stats: algo2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _EngineStatBlock(
                  label: 'Algo 3 (1:2)',
                  color: c.gold,
                  stats: algo3,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EngineStatBlock(
                  label: 'Algo 4 (1:2.1)',
                  color: c.algo4,
                  stats: algo4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EngineStatBlock extends StatelessWidget {
  final String label;
  final Color color;
  final SignalStats stats;

  const _EngineStatBlock({
    required this.label,
    required this.color,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pf = stats.profitFactor;
    final pfLabel = stats.closed == 0
        ? '-'
        : pf.isInfinite
            ? 'inf'
            : pf.toStringAsFixed(2);
    final wrLabel = stats.closed == 0 ? '-' : '${(stats.winRate * 100).toStringAsFixed(0)}%';
    final positive = stats.totalR >= 0;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.t2,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${positive ? '+' : ''}${stats.totalR.toStringAsFixed(1)}R',
            style: TextStyle(
              color: stats.closed == 0 ? c.t3 : (positive ? c.long : c.short),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${stats.wins}W/${stats.losses}L · PF $pfLabel · $wrLabel',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.t3,
              fontSize: 10.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final TradeSignal signal;

  const _FeaturedCard({required this.signal});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isLong = signal.direction == SignalDirection.long;
    final color = isLong ? c.long : c.short;
    final label = isLong ? 'LONG' : 'SHORT';

    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SignalDetailScreen(signal: signal)),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'LATEST SIGNAL',
                        style: TextStyle(
                          color: c.t3,
                          fontSize: 10.5,
                          letterSpacing: 0.9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.accentBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          signal.strategyLabel,
                          style: TextStyle(
                            color: c.accent,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    signal.pair,
                    style: TextStyle(
                      color: c.t1,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  Text(
                    '${signal.rrLabel} R:R',
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _InfoTile(label: 'ENTRY', value: fmtPrice(signal.entry), valueColor: c.t1),
                  const SizedBox(width: 8),
                  _InfoTile(label: 'STOP', value: fmtPrice(signal.stopLoss), valueColor: c.short),
                  const SizedBox(width: 8),
                  _InfoTile(label: 'TARGET', value: fmtPrice(signal.takeProfit), valueColor: c.long),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _InfoTile({required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border.withValues(alpha: 0.7)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: c.t3,
                fontSize: 9.5,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String tag;

  const _SectionHeader({required this.title, required this.tag});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(color: c.t1, fontSize: 17, fontWeight: FontWeight.w700),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: c.accentBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.accent.withValues(alpha: 0.25)),
          ),
          child: Text(
            tag,
            style: TextStyle(color: c.accent, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ViewAllBtn extends StatelessWidget {
  final VoidCallback onPressed;

  const _ViewAllBtn({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accentFill,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: const Text(
          'View All Signals',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
