import 'package:flutter/material.dart';
import '../models/monthly_summary.dart';
import '../models/signal.dart';
import '../services/supabase_service.dart';
import '../utils/format.dart';
import '../utils/remote_data.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/error_view.dart';
import '../widgets/signal_card.dart';
import '../widgets/ui.dart';

class SignalsScreen extends StatefulWidget {
  const SignalsScreen({super.key});

  @override
  State<SignalsScreen> createState() => _SignalsScreenState();
}

class _SignalsScreenState extends State<SignalsScreen>
    with RemoteData<SignalsScreen, List<TradeSignal>> {
  final _search = TextEditingController();

  // Null means "no filter".
  SignalResult? _result;
  SignalDirection? _direction;
  String? _strategy;

  @override
  Future<List<TradeSignal>> fetch() => SupabaseService.fetchSignals();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
        _search.clear();
        _result = null;
        _direction = null;
        _strategy = null;
      });

  @override
  Widget build(BuildContext context) {
    final all = data ?? const <TradeSignal>[];
    final query = _search.text.trim().toUpperCase();
    // The counts on the result filters describe what tapping them would show,
    // so they follow the search, direction and engine filters.
    final matching = all
        .where((s) =>
            s.pair.contains(query) &&
            (_direction == null || s.direction == _direction) &&
            (_strategy == null || s.strategy == _strategy))
        .toList();
    final counts = SignalStats.from(matching);
    final visible = _result == null
        ? matching
        : matching.where((s) => s.outcome == _result).toList();
    final overall = SignalStats.from(all);

    return Scaffold(
      body: SafeArea(
        child: error != null
            ? ErrorView(error: error!, onRetry: refresh)
            : FilteredFeed(
                onRefresh: refresh,
                header: [
                  PageTitle(
                    'Signals',
                    subtitle: overall.closed == 0
                        ? 'Perpetual futures'
                        : 'Since ${fmtDay(all.last.timestamp)} · '
                            '${overall.winRateLabel} win rate',
                  ),
                  const SizedBox(height: 12),
                  const DisclaimerBanner(),
                  const SizedBox(height: 12),
                  _searchField(),
                ],
                filterRows: [
                  [
                    for (final (label, count, value) in [
                      ('All', counts.total, null),
                      ('Open', counts.pending, SignalResult.pending),
                      ('Won', counts.wins, SignalResult.win),
                      ('Lost', counts.losses, SignalResult.loss),
                      ('Expired', counts.expired, SignalResult.expired),
                    ])
                      FilterPill(
                        label: '$label $count',
                        selected: _result == value,
                        onTap: () => setState(() => _result = value),
                      ),
                  ],
                  [
                    for (final (label, value) in const [
                      ('Long', SignalDirection.long),
                      ('Short', SignalDirection.short),
                    ])
                      FilterPill(
                        label: label,
                        selected: _direction == value,
                        onTap: () => setState(() =>
                            _direction = _direction == value ? null : value),
                      ),
                    for (final e in engines.entries)
                      FilterPill(
                        label: e.value.name,
                        selected: _strategy == e.key,
                        onTap: () => setState(() =>
                            _strategy = _strategy == e.key ? null : e.key),
                      ),
                  ],
                ],
                itemCount: data == null ? null : visible.length,
                itemBuilder: (_, i) => SignalCard(signal: visible[i]),
                empty: all.isEmpty
                    ? const EmptyView(
                        icon: Icons.candlestick_chart_outlined,
                        title: 'No signals yet',
                        subtitle: 'The engines check the market every hour.',
                      )
                    : EmptyView(
                        icon: Icons.search_off_rounded,
                        title: 'No matching signals',
                        action: TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Clear filters'),
                        ),
                      ),
              ),
      ),
    );
  }

  Widget _searchField() => TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        autocorrect: false,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search a pair, e.g. BTC',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => setState(_search.clear),
                ),
        ),
      );
}
