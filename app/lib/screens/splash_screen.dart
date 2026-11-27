import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Entrance — runs once
  late final AnimationController _enterCtrl;
  // Continuous logo glow pulse
  late final AnimationController _pulseCtrl;
  // Spinning arc rings
  late final AnimationController _spinCtrl;
  // Bouncing loading dots
  late final AnimationController _dotCtrl;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _dotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _enterCtrl.forward();

    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted) Navigator.of(context).pushReplacementNamed('/disclaimer');
    });
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _pulseCtrl.dispose();
    _spinCtrl.dispose();
    _dotCtrl.dispose();
    super.dispose();
  }

  // Convenience: create an animated value from the entrance controller
  Animation<T> _enter<T>(
    Tween<T> tween,
    double start,
    double end, {
    Curve curve = Curves.easeOut,
  }) =>
      tween.animate(
        CurvedAnimation(
          parent: _enterCtrl,
          curve: Interval(start, end, curve: curve),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final logoScale = _enter(
      Tween(begin: 0.0, end: 1.0), 0.0, 0.55,
      curve: Curves.elasticOut,
    );
    final logoFade = _enter(Tween(begin: 0.0, end: 1.0), 0.0, 0.35);

    final titleFade = _enter(Tween(begin: 0.0, end: 1.0), 0.38, 0.65);
    final titleSlide = _enter(
      Tween(begin: const Offset(0, 0.35), end: Offset.zero), 0.38, 0.65,
      curve: Curves.easeOutCubic,
    );

    final tagFade  = _enter(Tween(begin: 0.0, end: 1.0), 0.60, 0.90);
    final tagSlide = _enter(
      Tween(begin: const Offset(0, 0.5), end: Offset.zero), 0.60, 0.90,
      curve: Curves.easeOutCubic,
    );

    final bottomFade = _enter(Tween(begin: 0.0, end: 1.0), 0.75, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1528),
      body: Stack(
        children: [
          const Positioned.fill(child: _Background()),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 168,
                  height: 168,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer spinning arc (cobalt sky, clockwise)
                      AnimatedBuilder(
                        animation: _spinCtrl,
                        builder: (context, child) => CustomPaint(
                          size: const Size(164, 164),
                          painter: _ArcPainter(
                            angle: _spinCtrl.value * 2 * pi,
                            color: const Color(0xFF60A5FA),
                            sweep: 2.0,
                            strokeWidth: 2.0,
                            opacity: 0.80,
                          ),
                        ),
                      ),

                      // Inner spinning arc (gold, counter-clockwise)
                      AnimatedBuilder(
                        animation: _spinCtrl,
                        builder: (context, child) => CustomPaint(
                          size: const Size(134, 134),
                          painter: _ArcPainter(
                            angle: pi + _spinCtrl.value * 2 * pi * -0.65,
                            color: const Color(0xFFFBBF24),
                            sweep: 1.3,
                            strokeWidth: 1.5,
                            opacity: 0.65,
                          ),
                        ),
                      ),

                      // Logo with pulsing glow
                      FadeTransition(
                        opacity: logoFade,
                        child: ScaleTransition(
                          scale: logoScale,
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, child) => Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2563EB).withValues(
                                      alpha: 0.38 + _pulseCtrl.value * 0.42,
                                    ),
                                    blurRadius: 28 + _pulseCtrl.value * 24,
                                    spreadRadius: 2 + _pulseCtrl.value * 8,
                                  ),
                                ],
                              ),
                              child: child,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                FadeTransition(
                  opacity: titleFade,
                  child: SlideTransition(
                    position: titleSlide,
                    child: const Text(
                      'Zenviq',
                      style: TextStyle(
                        color: Color(0xFFF8FAFC),
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.4,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                FadeTransition(
                  opacity: tagFade,
                  child: SlideTransition(
                    position: tagSlide,
                    child: const Text(
                      'Crypto Perpetual Futures Signals',
                      style: TextStyle(
                        color: Color(0xFFBFDBFE),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 52,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: bottomFade,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BouncingDots(controller: _dotCtrl),
                  const SizedBox(height: 14),
                  const Text(
                    'Loading signals...',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Background subtle blue radial accent
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -140,
          right: -100,
          child: _RadialGlow(
            color: const Color(0xFF1E3A8A),
            size: 420,
            opacity: 0.20,
          ),
        ),
      ],
    );
  }
}

class _RadialGlow extends StatelessWidget {
  final Color color;
  final double size;
  final double opacity;

  const _RadialGlow({required this.color, required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: opacity), Colors.transparent],
        ),
      ),
    );
  }
}

// Spinning arc ring
class _ArcPainter extends CustomPainter {
  final double angle;
  final Color color;
  final double sweep;
  final double strokeWidth;
  final double opacity;

  const _ArcPainter({
    required this.angle,
    required this.color,
    this.sweep = 2.0,
    this.strokeWidth = 2.0,
    this.opacity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth;

    // Main arc
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle,
      sweep,
      false,
      paint,
    );

    // Fading tail
    paint.color = color.withValues(alpha: opacity * 0.2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle + sweep,
      sweep * 0.35,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.angle != angle;
}

// Three bouncing dots loading indicator
class _BouncingDots extends StatelessWidget {
  final AnimationController controller;

  const _BouncingDots({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // Stagger each dot by 0.22 of the cycle
            final offset = i * 0.22;
            final raw = (controller.value - offset) % 1.0;
            // Half-sine to get 0→1→0 within first half of cycle
            final t = raw < 0.5 ? raw * 2 : 0.0;
            final bounce = sin(t * pi);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.translate(
                offset: Offset(0, -bounce * 10),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.lerp(
                      const Color(0xFF1E293B),
                      const Color(0xFF3B82F6),
                      bounce,
                    ),
                    boxShadow: bounce > 0.3
                        ? [
                            BoxShadow(
                              color: const Color(0xFF3B82F6)
                                  .withValues(alpha: bounce * 0.6),
                              blurRadius: 8,
                              spreadRadius: 1,
                            )
                          ]
                        : null,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
