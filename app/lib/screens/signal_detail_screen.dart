import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/signal.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/signal_card.dart';
import '../widgets/ui.dart';
import 'notification_settings_screen.dart';

class SignalDetailScreen extends StatelessWidget {
  final TradeSignal signal;

  const SignalDetailScreen({super.key, required this.signal});

  void _copyLevels(BuildContext context) {
    final side = signal.direction == SignalDirection.long ? 'LONG' : 'SHORT';
    // Exact prices, not the rounded ones on screen: these go into an order.
    Clipboard.setData(ClipboardData(
        text: '${signal.pair} $side (${signal.engine.name})\n'
            'Entry: \$${signal.entry}\n'
            'Stop: \$${signal.stopLoss}\n'
            'Target: \$${signal.takeProfit} (${signal.rrLabel})'));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
        content: Text('Signal levels copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ));
  }

  String _fromEntry(double price) =>
      '${((price - signal.entry).abs() / signal.entry * 100).toStringAsFixed(1)}% away';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = signal;
    final (headline, caption, color) = signalStatus(s, c);

    return Scaffold(
      appBar: AppBar(title: Text(s.pair)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Text(headline,
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabularDigits,
                )),
            if (caption.isNotEmpty)
              Text(caption, style: TextStyle(color: c.t1, fontSize: 14)),
            const SizedBox(height: 4),
            signalSide(s),
            const SizedBox(height: 16),
            RowsCard(
              rows: [
                if (s.isPending && s.latestPrice != null)
                  _Level('Last price', fmtPrice(s.latestPrice!)),
                if (s.closePrice != null)
                  _Level('Closed at', fmtPrice(s.closePrice!)),
                _Level('Entry', fmtPrice(s.entry),
                    note: s.entryConfirmed ? 'filled' : 'not filled'),
                _Level('Stop loss', fmtPrice(s.stopLoss),
                    note: _fromEntry(s.stopLoss), color: c.short),
                _Level('Take profit', fmtPrice(s.takeProfit),
                    note: _fromEntry(s.takeProfit), color: c.long),
                _Level('Posted', fmtDateTime(s.timestamp)),
                if (s.isPending && s.hasExpiry)
                  _Level('Time limit', fmtDateTime(s.expiresAt!)),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Risk and reward', note: 'Per coin'),
                  const SizedBox(height: 10),
                  StatRow([
                    ('Risk', fmtPrice((s.entry - s.stopLoss).abs()), c.short),
                    ('Reward', fmtPrice((s.takeProfit - s.entry).abs()), c.long),
                    ('Ratio', s.rrLabel, null),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextSection(s.engine.title, '${s.engine.about} ${s.engine.rules}.'),
            if (s.isPending) ...[
              ElevatedButton.icon(
                onPressed: () => _copyLevels(context),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy Trade Levels'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen()),
                ),
                icon: const Icon(Icons.notifications_none_rounded, size: 18),
                label: const Text('Alert Preferences'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Level extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Color? color;

  const _Level(this.label, this.value, {this.note, this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      children: [
        Text(note == null ? label : '$label, $note',
            style: TextStyle(color: c.t2, fontSize: 14)),
        Text(value,
            style: TextStyle(
              color: color ?? c.t1,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFeatures: tabularDigits,
            )),
      ],
    );
  }
}
