import 'package:flutter/material.dart';
import '../models/new_listing_short.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'ui.dart';

/// Card for a "new listing short". Always a SHORT: the strategy has no longs.
class NewListingShortCard extends StatelessWidget {
  final NewListingShort signal;

  const NewListingShortCard({super.key, required this.signal});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = signal;
    final move = s.movePercent;
    return TradeCard(
      title: s.assetLabel,
      side: SideLabel(isLong: false, details: 'Listed ${fmtDay(s.listingDate)}'),
      status: move == null
          ? (s.exitReasonLabel, '', c.t1)
          : (fmtPct(move, 1), s.exitReasonLabel, c.forResult(fmtPct(move, 1))),
      bar: switch (s.result) {
        ShortResult.win => c.long,
        ShortResult.loss || ShortResult.pending => c.short,
        ShortResult.expired => c.t3,
      },
      levels: [
        ('Entry', fmtPrice(s.entry), null),
        ('Stop +30%', fmtPrice(s.stopPrice), c.short),
        ('Target -50%', fmtPrice(s.lockPrice), c.long),
      ],
      footer: [
        'Opened ${fmtDay(s.timestamp)}',
        if (s.isPending && s.latestPrice != null)
          'Last price ${fmtPrice(s.latestPrice!)}',
        if (s.isPending && s.expiresAt != null) s.expiryLabel,
        if (s.closedAt != null) 'Closed ${fmtDay(s.closedAt!)}',
      ].join(' · '),
    );
  }
}
