import 'package:flutter/material.dart';
import '../models/signal.dart';
import '../widgets/ui.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('How signals work')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          children: [
            const TextSection(
              'Placing the trade',
              'The entry is a limit price. "Waiting" means the market has not '
                  'reached it yet, so there is no trade. "Active" means the entry '
                  'was filled. The stop is where the loss is taken and the target '
                  'is where the profit is taken.',
            ),
            const TextSection(
              'When a signal ends',
              'It ends at the target, at the stop or at its time limit. At the '
                  'time limit the trade is closed at the current price and counts '
                  'as won or lost by what it made. Prices are checked once an '
                  'hour, so a result can appear a little late.',
            ),
            const TextSection(
              'What R means',
              '1R is the amount risked on one trade: the distance from entry to '
                  'stop. With a 4.5% stop and a 9% target, a win is +2R and a loss '
                  'is -1R. The sum of R shows whether the winners pay for the '
                  'losers, which a win rate alone does not. R puts the same risk '
                  'on every trade. The dollar results in Analytics put the same '
                  'stake on every trade, so the two can differ.',
            ),
            const TextSection(
              'What profit factor (PF) means',
              'Everything the winners made, divided by everything the losers '
                  'cost, both in R. At 1.50 an engine won 1.5R for every 1R it '
                  'lost. Below 1.00 it loses, however high its win rate is.',
            ),
            const TextSection(
              'How much to risk',
              'Never more than 2-3% of your capital on one trade.',
            ),
            for (final e in engines.values)
              TextSection(e.title, '${e.about} ${e.rules}.'),
            const TextSection(
              'New listing shorts',
              'Shorts Binance coins 27 to 33 days after they were listed. The '
                  'stop is 30% above the entry, the target 50% below it, and a '
                  'trade is closed after 30 days.',
            ),
          ],
        ),
      ),
    );
  }
}
