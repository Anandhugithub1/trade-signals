import 'package:flutter/material.dart';
import '../models/monthly_summary.dart';
import '../models/signal.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'ui.dart';

/// The oldest months were stored without a split, so they are not in here.
List<RecordEntry> _split(List<RecordEntry> record) =>
    record.where((e) => e.strategy != null).toList();

/// What PF means, under every table that uses it.
class _ProfitFactorNote extends StatelessWidget {
  final String more;

  const _ProfitFactorNote([this.more = '']);

  @override
  Widget build(BuildContext context) => Text(
        'PF (profit factor) is the R won for every 1R lost. Above 1.00 is a '
        'gain.$more',
        style: TextStyle(color: context.colors.t2, fontSize: 12, height: 1.45),
      );
}

/// The live engines side by side, for Home.
class EngineComparison extends StatelessWidget {
  final List<RecordEntry> record;

  const EngineComparison({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('Algo comparison', note: recordPeriod(_split(record))),
          const SizedBox(height: 10),
          ResultTable(
            headers: const ['Algo', 'W / L', 'Win', 'PF', 'Net'],
            rows: [
              for (final MapEntry(key: e, value: s)
                  in statsByEngine(record).entries.take(engines.length))
                (
                  e.name,
                  '${e.style} ${e.ratio}',
                  [
                    '${s.wins} / ${s.losses}',
                    s.winRateLabel,
                    s.profitFactorLabel,
                    s.closed == 0 ? '-' : fmtR(s.totalR),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 4),
          const _ProfitFactorNote(),
        ],
      ),
    );
  }
}

/// Every engine with its rules and what it made at [stake] per trade. The
/// retired ones are included, so the rows add up to the last one.
class EngineBreakdown extends StatelessWidget {
  final List<RecordEntry> record;
  final double stake;

  const EngineBreakdown({super.key, required this.record, required this.stake});

  @override
  Widget build(BuildContext context) {
    final split = _split(record);
    return RowsCard(
      title: 'Algo breakdown',
      note: recordPeriod(split),
      rows: [
        for (final (title, rules, s) in [
          for (final MapEntry(key: e, value: s) in statsByEngine(split).entries)
            (e.ratio.isEmpty ? e.title : '${e.title} (${e.ratio})', e.rules, s),
          ('All engines', 'Live and retired together', totalOf(split)),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResultRow(
                title: title,
                value: s.closed == 0 ? '-' : fmtUsd(stake * s.totalPct / 100),
                detail: rules,
                valueDetail: s.closed == 0 ? '' : fmtR(s.totalR),
              ),
              const SizedBox(height: 10),
              StatRow([
                ('Signals', '${s.total}', null),
                ('W / L', '${s.wins} / ${s.losses}', null),
                ('Win rate', s.winRateLabel, null),
                ('PF', s.profitFactorLabel, null),
              ]),
            ],
          ),
        const _ProfitFactorNote(
            ' Dollars put the same stake on every trade and R the same risk, '
            'so the two can differ.'),
      ],
    );
  }
}
