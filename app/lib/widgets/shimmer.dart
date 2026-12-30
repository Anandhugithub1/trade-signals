import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Loading placeholder with a highlight band that sweeps from left to right.
class ShimmerBox extends StatefulWidget {
  final double height;

  const ShimmerBox({super.key, required this.height});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              // Band sweeps from off-screen left to off-screen right
              begin: Alignment(-1.5 + t * 4, -0.2),
              end: Alignment(0.0 + t * 4, 0.2),
              colors: [c.card, c.border, c.card],
            ),
          ),
        );
      },
    );
  }
}
