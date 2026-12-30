import 'package:flutter/material.dart';
import '../models/monthly_summary.dart';
import '../models/new_listing_short.dart';
import '../services/supabase_service.dart';
import '../utils/format.dart';
import '../utils/remote_data.dart';
import '../widgets/engine_results.dart';
import '../widgets/error_view.dart';
import '../widgets/shimmer.dart';
import '../widgets/ui.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with RemoteData<AnalyticsScreen, AnalyticsData> {
  static const _assumption =
      'The same stake on every signal, without leverage and before fees.';

  double _stake = 50;
  bool _showShorts = false;

  @override
  Future<AnalyticsData> fetch() => SupabaseService.fetchAnalytics();

  String get _heroTitle => 'At \$${_stake.round()} per trade';

  /// Dollars from a sum of price moves in %.
  double _usd(double pct) => _stake * pct / 100;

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
                    PageTitle(
                      'Analytics',
                      subtitle: 'If you had taken every signal',
                      trailing: IconButton(
                        tooltip: 'Refresh',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: refresh,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _stakeCard(),
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      expandedInsets: EdgeInsets.zero,
                      showSelectedIcon: false,
                      // Named after their tabs; longer labels are clipped in large text.
                      segments: const [
                        ButtonSegment(value: false, label: Text('Signals')),
                        ButtonSegment(value: true, label: Text('Shorts')),
                      ],
                      selected: {_showShorts},
                      onSelectionChanged: (s) =>
                          setState(() => _showShorts = s.single),
                    ),
                    const SizedBox(height: 12),
                    if (d == null)
                      for (final h in const [250.0, 480.0, 320.0])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ShimmerBox(height: h),
                        )
                    else if (_showShorts)
                      ..._shorts(d.shorts)
                    else
                      ..._futures(d.record),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _stakeCard() {
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              const Text('Stake per trade', style: heading),
              Text('\$${_stake.round()}',
                  style: heading.copyWith(fontFeatures: tabularDigits)),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              for (final v in const [25.0, 50.0, 100.0, 250.0, 500.0])
                FilterPill(
                  label: '\$${v.round()}',
                  selected: _stake == v,
                  onTap: () => setState(() => _stake = v),
                ),
            ],
          ),
          Slider(
            value: _stake,
            min: 10,
            max: 1000,
            divisions: 99,
            semanticFormatterCallback: (v) => '${v.round()} dollars per trade',
            onChanged: (v) => setState(() => _stake = v),
          ),
        ],
      ),
    );
  }

  List<Widget> _futures(List<RecordEntry> record) {
    final stats = totalOf(record);
    return [
      PerformanceHero(
        title: _heroTitle,
        period: recordPeriod(record),
        headline: fmtUsd(_usd(stats.totalPct)),
        caption: _assumption,
        wins: stats.wins,
        losses: stats.losses,
        extra: [('Expired', '${stats.expired}'), ('Open', '${stats.pending}')],
      ),
      const SizedBox(height: 12),
      EngineBreakdown(record: record, stake: _stake),
      if (stats.closed > 0) ...[
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle('Monthly results', note: _heroTitle),
              const SizedBox(height: 10),
              ResultTable(
                headers: const ['Month', 'W / L', 'Win rate', 'Net'],
                rows: [
                  for (final MapEntry(key: month, value: s)
                      in statsByMonth(record).entries)
                    if (s.closed > 0)
                      (
                        fmtMonth(month),
                        '',
                        [
                          '${s.wins} / ${s.losses}',
                          s.winRateLabel,
                          fmtUsd(_usd(s.totalPct)),
                        ],
                      ),
                ],
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _shorts(Results<NewListingShort> d) {
    final stats = totalOf(d.record);
    final closed = d.trades.where((s) => !s.isPending).toList();
    return [
      PerformanceHero(
        title: _heroTitle,
        period: recordPeriod(d.record),
        headline: fmtUsd(_usd(stats.totalPct)),
        caption: '${fmtPct(stats.totalPct, 1)} in total, '
            '${fmtPct(stats.averagePct, 1)} on average. $_assumption',
        wins: stats.wins,
        losses: stats.losses,
        extra: [('Open', '${stats.pending}'), ('Total', '${stats.total}')],
      ),
      const SizedBox(height: 12),
      if (closed.isEmpty)
        const AppCard(
          child: EmptyView(
              icon: Icons.trending_down_rounded,
              title: 'No closed shorts in the last 90 days'),
        )
      else
        RowsCard(
          title: 'Closed shorts',
          // Older ones are deleted, but still count in the card above.
          note: closed.length < stats.finished ? 'Last 90 days' : null,
          rows: [
            for (final s in closed)
              ResultRow(
                title: s.assetLabel,
                value: s.pnlPct == null ? '-' : fmtUsd(_usd(s.pnlPct!)),
                detail: 'Entry ${fmtPrice(s.entry)} · ${s.exitReasonLabel}',
                valueDetail: s.pnlPct == null ? '' : fmtPct(s.pnlPct!, 1),
              ),
          ],
        ),
    ];
  }
}
