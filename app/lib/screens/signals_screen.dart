import 'package:flutter/material.dart';
import '../models/signal.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../widgets/signal_card.dart';
import '../widgets/error_view.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/shimmer.dart';
import 'signal_detail_screen.dart';

class SignalsScreen extends StatefulWidget {
  const SignalsScreen({super.key});

  @override
  State<SignalsScreen> createState() => _SignalsScreenState();
}

class _SignalsScreenState extends State<SignalsScreen> {
  String _dirFilter = 'All';
  String _resFilter = 'All';
  String _engineFilter = 'All';   // All | Breakout (new) | Momentum (legacy)
  String _search = '';
  final _ctrl = TextEditingController();
  List<TradeSignal> _signals = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await SupabaseService.fetchSignals();
      if (mounted) setState(() { _signals = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<TradeSignal> get _filtered {
    final q = _search.toLowerCase();
    return _signals.where((s) {
      final matchSearch = q.isEmpty || s.pair.toLowerCase().contains(q);
      final matchDir = _dirFilter == 'All' ||
          (_dirFilter == 'Long' && s.direction == SignalDirection.long) ||
          (_dirFilter == 'Short' && s.direction == SignalDirection.short);
      final matchRes = _resFilter == 'All' ||
          (_resFilter == 'Active' && s.isPending) ||
          (_resFilter == 'Won' && s.isWin) ||
          (_resFilter == 'Lost' && s.isLoss) ||
          (_resFilter == 'Expired' && s.isExpired);
      // Four engines run side by side
      final matchEngine = _engineFilter == 'All' ||
          (_engineFilter == 'Algo 1' && s.isAlgo1) ||
          (_engineFilter == 'Algo 2' && s.isAlgo2) ||
          (_engineFilter == 'Algo 3' && s.isAlgo3) ||
          (_engineFilter == 'Algo 4' && s.isAlgo4);
      return matchSearch && matchDir && matchRes && matchEngine;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final stats = SignalStats.from(_signals);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(c, stats),
                  const SizedBox(height: 12),
                  const DisclaimerBanner(),
                  const SizedBox(height: 12),
                  _buildSearch(c),
                  const SizedBox(height: 12),
                  _buildDirFilters(c),
                  const SizedBox(height: 8),
                  _buildResFilters(c, stats),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildList(c)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors c, SignalStats stats) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      children: [
        Text('Signals',
            style: TextStyle(
                color: c.t1, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        // Win/Loss ratio summary
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatChip(label: '${stats.wins}W', color: c.long, bg: c.longBg),
            const SizedBox(width: 5),
            _StatChip(label: '${stats.losses}L', color: c.short, bg: c.shortBg),
            const SizedBox(width: 5),
            _StatChip(
              label: '${(stats.winRate * 100).toStringAsFixed(0)}%',
              color: stats.winRate >= 0.6 ? c.long : c.gold,
              bg: stats.winRate >= 0.6 ? c.longBg : c.goldBg,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearch(AppColors c) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: TextField(
        controller: _ctrl,
        onChanged: (v) => setState(() => _search = v),
        style: TextStyle(color: c.t1, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search pair...',
          hintStyle: TextStyle(color: c.t3, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: c.t3, size: 18),
          suffixIcon: _search.isNotEmpty
              ? GestureDetector(
                  onTap: () => setState(() {
                    _search = '';
                    _ctrl.clear();
                  }),
                  child: Icon(Icons.close, color: c.t3, size: 16),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  // Direction + engine filters. Horizontally scrollable: six pills do not
  // fit on a 360dp phone, and a fixed Row would clip them the way the
  // signal card header did.
  Widget _buildDirFilters(AppColors c) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'All',
            active: _dirFilter == 'All',
            color: c.accent,
            onTap: () => setState(() => _dirFilter = 'All'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Long',
            active: _dirFilter == 'Long',
            color: c.long,
            onTap: () => setState(() => _dirFilter = 'Long'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Short',
            active: _dirFilter == 'Short',
            color: c.short,
            onTap: () => setState(() => _dirFilter = 'Short'),
          ),
          // Divider between direction and engine filters
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: c.border,
          ),
          _FilterPill(
            label: 'Algo 1',
            active: _engineFilter == 'Algo 1',
            color: c.long,
            onTap: () => setState(() => _engineFilter =
                _engineFilter == 'Algo 1' ? 'All' : 'Algo 1'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Algo 2 (1:2)',
            active: _engineFilter == 'Algo 2',
            color: c.accent,
            onTap: () => setState(() => _engineFilter =
                _engineFilter == 'Algo 2' ? 'All' : 'Algo 2'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Algo 3 (1:2)',
            active: _engineFilter == 'Algo 3',
            color: c.gold,
            onTap: () => setState(() => _engineFilter =
                _engineFilter == 'Algo 3' ? 'All' : 'Algo 3'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Algo 4 (1:2.1)',
            active: _engineFilter == 'Algo 4',
            color: c.algo4,
            onTap: () => setState(() => _engineFilter =
                _engineFilter == 'Algo 4' ? 'All' : 'Algo 4'),
          ),
        ],
      ),
    );
  }

  // Result filter row
  // Scrollable like the filters above: five pills with counts overflowed a
  // 360dp phone at normal text size.
  Widget _buildResFilters(AppColors c, SignalStats stats) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'All results',
            active: _resFilter == 'All',
            color: c.accent,
            onTap: () => setState(() => _resFilter = 'All'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Active ${stats.pending}',
            active: _resFilter == 'Active',
            color: c.accent,
            onTap: () => setState(() => _resFilter = 'Active'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Won ${stats.wins}',
            active: _resFilter == 'Won',
            color: c.long,
            onTap: () => setState(() => _resFilter = 'Won'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Lost ${stats.losses}',
            active: _resFilter == 'Lost',
            color: c.short,
            onTap: () => setState(() => _resFilter = 'Lost'),
          ),
          const SizedBox(width: 7),
          _FilterPill(
            label: 'Expired ${stats.expired}',
            active: _resFilter == 'Expired',
            color: c.t2,
            onTap: () => setState(() => _resFilter = 'Expired'),
          ),
        ],
      ),
    );
  }

  Widget _buildList(AppColors c) {
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const NeverScrollableScrollPhysics(),
        children: List.generate(
          6,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: ShimmerBox(
                height: 130, borderRadius: BorderRadius.all(Radius.circular(12))),
          ),
        ),
      );
    }
    if (_error != null) {
      return ErrorView(error: _error!, onRetry: _load);
    }
    if (_filtered.isEmpty) {
      return EmptyView(
        icon: _signals.isEmpty ? Icons.candlestick_chart_outlined : Icons.search_off_rounded,
        title: _signals.isEmpty ? 'No signals yet' : 'No matches',
        subtitle: _signals.isEmpty
            ? 'Signals will appear here once the generator runs.'
            : 'Try adjusting your search or filters.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: c.accent,
      backgroundColor: c.card,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => SignalCard(
          signal: _filtered[i],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => SignalDetailScreen(signal: _filtered[i])),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _StatChip({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _FilterPill(
      {required this.label,
      required this.active,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active ? color.withValues(alpha: 0.5) : c.border),
        ),
        child: Text(label,
            style: TextStyle(
                color: active ? color : c.t2,
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
      ),
    );
  }
}
