import 'package:flutter/material.dart';
import '../models/monthly_summary.dart';
import '../models/new_listing_short.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../utils/remote_data.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/error_view.dart';
import '../widgets/new_listing_short_card.dart';
import '../widgets/ui.dart';

/// Shorts on Binance perps 27-33 days after listing, from the
/// `new_listing_shorts` table that "short new listings/" fills.
class NewListingShortsScreen extends StatefulWidget {
  const NewListingShortsScreen({super.key});

  @override
  State<NewListingShortsScreen> createState() => _NewListingShortsScreenState();
}

class _NewListingShortsScreenState extends State<NewListingShortsScreen>
    with RemoteData<NewListingShortsScreen, Results<NewListingShort>> {
  ShortResult? _result; // null shows all

  @override
  Future<Results<NewListingShort>> fetch() => SupabaseService.fetchShortResults();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = data?.trades ?? const <NewListingShort>[];
    final counts = totalOf(all.map(shortEntry));
    final record = data?.record ?? const <RecordEntry>[];
    final stats = totalOf(record);
    final visible = _result == null
        ? all
        : all.where((s) => s.result == _result).toList();

    return Scaffold(
      body: SafeArea(
        child: error != null
            ? ErrorView(error: error!, onRetry: refresh)
            : FilteredFeed(
                onRefresh: refresh,
                header: [
                  const PageTitle('New listing shorts',
                      subtitle: 'Binance coins a month after listing'),
                  const SizedBox(height: 12),
                  const DisclaimerBanner(
                    message: 'Shorting new coins is high risk: the stop is 30% away. '
                        'Never risk more than 2-3% of capital per trade.',
                  ),
                  const SizedBox(height: 12),
                  if (stats.closed > 0)
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionTitle('Statistics', note: recordPeriod(record)),
                          const SizedBox(height: 12),
                          StatRow([
                            ('Average', fmtPct(stats.averagePct, 1),
                                c.forResult(fmtPct(stats.averagePct, 1))),
                            ('Won', '${stats.wins}', null),
                            ('Lost', '${stats.losses}', null),
                            ('Win rate', stats.winRateLabel, null),
                          ]),
                          if (counts.finished < stats.finished) ...[
                            const SizedBox(height: 10),
                            Text('The list below covers the last 90 days.',
                                style: TextStyle(color: c.t2, fontSize: 12)),
                          ],
                        ],
                      ),
                    ),
                ],
                filterRows: [
                  [
                    for (final (label, count, value) in [
                      ('All', counts.total, null),
                      ('Open', counts.pending, ShortResult.pending),
                      ('Won', counts.wins, ShortResult.win),
                      ('Lost', counts.losses, ShortResult.loss),
                    ])
                      FilterPill(
                        label: '$label $count',
                        selected: _result == value,
                        onTap: () => setState(() => _result = value),
                      ),
                  ],
                ],
                itemCount: data == null ? null : visible.length,
                itemBuilder: (_, i) => NewListingShortCard(signal: visible[i]),
                empty: all.isEmpty
                    ? const EmptyView(
                        icon: Icons.trending_down_rounded,
                        title: 'No shorts yet',
                        subtitle: 'One appears here when a Binance coin turns '
                            '27-33 days old.',
                      )
                    : const EmptyView(
                        icon: Icons.search_off_rounded, title: 'No matching shorts'),
              ),
      ),
    );
  }
}
