import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/ui.dart';

class DisclaimerScreen extends StatefulWidget {
  /// True shows the accept button (first launch); false is a normal page with a
  /// back button.
  final bool isOnboarding;

  const DisclaimerScreen({super.key, this.isOnboarding = false});

  @override
  State<DisclaimerScreen> createState() => _DisclaimerScreenState();
}

class _DisclaimerScreenState extends State<DisclaimerScreen> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar:
          widget.isOnboarding ? null : AppBar(title: const Text('Risk disclaimer')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, widget.isOnboarding ? 24 : 8, 20, 8),
          children: [
            if (widget.isOnboarding) ...[
              const PageTitle('Risk disclaimer'),
              const SizedBox(height: 8),
            ],
            Text(
              'Please read carefully before using Zenviq signals. Trading involves '
              'substantial risk of loss.',
              style: TextStyle(color: c.t1, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 20),
            const TextSection(
              'Risk no more than 3% per trade',
              'Never allocate more than 2-3% of your total trading capital to a '
                  'single position. This protects your account from catastrophic '
                  'loss if a trade goes against you, and keeps you in the game '
                  'long-term.',
            ),
            const TextSection(
              'Signals are not a get-rich scheme',
              'These signals are analytical tools, not guarantees. No signal '
                  'service, algorithm, or analyst can consistently predict market '
                  'direction. Past win rates do not guarantee future results. Treat '
                  'every signal critically.',
            ),
            const TextSection(
              'Crypto is extremely volatile',
              'Cryptocurrency markets can move 10-50% in hours without warning. '
                  'Flash crashes, whale manipulation, exchange halts, and extreme '
                  'spreads are common. Prices you see may not reflect the price you '
                  'actually fill at.',
            ),
            const TextSection(
              'Liquidity and market risks',
              'Low-cap tokens and altcoins can have extremely thin order books. '
                  'You may be unable to exit a position at your desired price, '
                  'resulting in significant slippage. Always check liquidity before '
                  'entering a trade.',
            ),
            const TextSection(
              'Only invest what you can afford to lose',
              'Never trade with money earmarked for rent, food, healthcare, or '
                  'emergency funds. The crypto market has wiped out portfolios '
                  'overnight. Your financial wellbeing must always come before any '
                  'trade.',
            ),
            const TextSection(
              'Not financial or legal advice',
              'Zenviq signals are provided for informational and educational '
                  'purposes only. They do not constitute financial, investment, '
                  'legal, or tax advice. Always consult a qualified financial '
                  'advisor before making investment decisions.',
            ),
            const TextSection(
              'Trade responsibly',
              'The market will always be here tomorrow. Protect your capital '
                  'first, profits second. No trade is worth your financial security.',
            ),
            if (widget.isOnboarding)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v!),
                title: const Text(
                  'I have read and understood the risks involved in '
                  'cryptocurrency trading and agree to trade responsibly.',
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: widget.isOnboarding
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: ElevatedButton(
                  onPressed: _accepted
                      ? () => Navigator.of(context).pushReplacementNamed('/main')
                      : null,
                  child: const Text('I Understand, Trade Responsibly',
                      textAlign: TextAlign.center),
                ),
              ),
            )
          : null,
    );
  }
}
