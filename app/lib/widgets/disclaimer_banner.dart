import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'ui.dart';

class DisclaimerBanner extends StatelessWidget {
  /// Risk text to show. Defaults to the crypto wording; a tab with a different
  /// kind of trade passes its own.
  final String message;

  const DisclaimerBanner({super.key, this.message = cryptoMessage});

  static const cryptoMessage =
      'Crypto is highly volatile. Never risk more than 2-3% of capital '
      'per trade. Signals are not financial advice.';

  static const optionsMessage =
      'Options can expire worthless; you can lose the entire premium. '
      'Never risk more than 2-3% of capital per trade. Signals are not '
      'financial advice.';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      bar: c.gold,
      color: c.goldBg,
      onTap: () => Navigator.of(context).pushNamed('/disclaimer/info'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: c.gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message,
                    style: TextStyle(color: c.t1, fontSize: 12, height: 1.45)),
                const SizedBox(height: 4),
                Text('Read more',
                    style: TextStyle(
                        color: c.gold, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
