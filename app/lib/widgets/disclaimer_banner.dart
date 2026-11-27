import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class DisclaimerBanner extends StatelessWidget {
  /// Risk text to show. Compactly summarized inline with a link to full
  /// disclosures via `/disclaimer/info`.
  final String message;

  const DisclaimerBanner({super.key, this.message = cryptoMessage});

  static const cryptoMessage =
      'Never risk >2-3% per trade · Not financial advice';

  static const stocksMessage =
      'Gap risk on swing holds · Max 2-3% risk · Not advice';

  static const optionsMessage =
      'Options can expire worthless · Max 2-3% risk · Not advice';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            color: c.t3,
            size: 14,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.t2,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => Navigator.of(context).pushNamed('/disclaimer/info'),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                'Read more',
                style: TextStyle(
                  color: c.accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
