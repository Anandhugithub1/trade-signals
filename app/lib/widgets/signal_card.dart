import 'package:flutter/material.dart';
import '../models/signal.dart';
import '../screens/signal_detail_screen.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'ui.dart';

/// What a signal is doing right now: headline, the words under it, and colour.
/// Shared by the feed card and the detail screen.
(String headline, String caption, Color color) signalStatus(
    TradeSignal s, AppColors c) {
  final move = s.movePercent;
  if (move != null) {
    final caption = switch (s.result) {
      SignalResult.pending => 'Active',
      SignalResult.win => 'Won',
      SignalResult.loss => 'Lost',
      SignalResult.expired => 'Closed at time limit',
    };
    return (fmtPct(move), caption, c.forResult(fmtPct(move)));
  }
  return switch (s.result) {
    SignalResult.win => ('Won', '', c.long),
    SignalResult.loss => ('Lost', '', c.short),
    SignalResult.expired when s.entryConfirmed =>
      ('Expired', 'close price unknown', c.t2),
    SignalResult.expired => ('Expired', 'entry never reached', c.t2),
    SignalResult.pending when s.entryConfirmed => ('Active', '', c.t1),
    SignalResult.pending => ('Waiting', 'for entry price', c.t2),
  };
}

SideLabel signalSide(TradeSignal s) => SideLabel(
      isLong: s.direction == SignalDirection.long,
      details: '${s.engine.name} · ${timeAgo(s.timestamp)}',
    );

class SignalCard extends StatelessWidget {
  final TradeSignal signal;

  /// Entry and current price on one line instead of all levels, for Home.
  final bool compact;

  const SignalCard({super.key, required this.signal, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = signal;
    return TradeCard(
      title: s.pair,
      side: signalSide(s),
      status: signalStatus(s, c),
      bar: switch (s.outcome) {
        SignalResult.win => c.long,
        SignalResult.loss => c.short,
        SignalResult.expired => c.t3,
        SignalResult.pending =>
          s.direction == SignalDirection.long ? c.long : c.short,
      },
      levels: [
        if (!compact) ...[
          ('Entry', fmtPrice(s.entry), null),
          ('Stop', fmtPrice(s.stopLoss), c.short),
          ('Target', fmtPrice(s.takeProfit), c.long),
          ('R:R', s.rrLabel, null),
        ],
      ],
      footer: [
        if (compact) 'Entry ${fmtPrice(s.entry)}',
        if (s.isPending && s.latestPrice != null)
          'Last price ${fmtPrice(s.latestPrice!)}',
        if (!compact && s.isPending && s.hasExpiry) s.expiryLabel,
        if (s.closePrice != null) 'Closed at ${fmtPrice(s.closePrice!)}',
      ].join(' · '),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SignalDetailScreen(signal: s)),
      ),
    );
  }
}
