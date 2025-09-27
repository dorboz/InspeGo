import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app_theme.dart';


class AnimatedGradientBackground extends StatefulWidget {
  final Widget child;
  const AnimatedGradientBackground({super.key, required this.child});

  @override
  State<AnimatedGradientBackground> createState() => _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    final List<Color> stops = isDark
        ? [
            AppTheme.brandBlueDark.withOpacity(0.95),
            AppTheme.brandBlue.withOpacity(0.90),
            AppTheme.brandOrange.withOpacity(0.22),
          ]
        : [
            const Color(0xFFEFF4FF),                 // coin très clair
            const Color(0xFFDDEAFF),                 // bleu glacier
            const Color(0xFFFFF1DA),                 // voile orangé très léger
            Colors.white.withOpacity(0.85),          // douceur globale
          ];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.98 + 0.04 * math.sin(t * 2 * math.pi), -1),
              end: Alignment(1, 1),
              stops: isDark ? const [0.0, 0.55, 1.0] : const [0.0, 0.40, 0.85, 1.0],
              colors: stops,
            ),
          ),
          child: Stack(children: [
            // Halos/Blobs : plus transparents en Light pour une UI plus "clean"
            _blob(
              pos: Offset(0.28 + 0.04 * math.sin(t * 2 * math.pi), 0.22),
              color: (isDark ? cs.secondary : cs.primary).withOpacity(isDark ? 0.22 : 0.12),
              size: isDark ? 260 : 300,
            ),
            _blob(
              pos: Offset(0.82, 0.78 + 0.03 * math.cos(t * 2 * math.pi)),
              color: (isDark ? cs.primary : cs.secondary).withOpacity(isDark ? 0.16 : 0.10),
              size: isDark ? 320 : 340,
            ),

            // Vague de bas : plus douce en Light
            Align(
              alignment: Alignment.bottomCenter,
              child: CustomPaint(
                size: const Size(double.infinity, 220),
                painter: _WavePainter(t, cs, lightMode: !isDark),
              ),
            ),

            // Vignette très légère (renforce la lisibilité du contenu)
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.transparent,
                    (isDark ? Colors.black : Colors.black).withOpacity(isDark ? 0.22 : 0.10),
                  ],
                  radius: 1.15,
                  center: Alignment.topCenter,
                ),
              ),
            ),

            // Contenu
            widget.child,
          ]),
        );
      },
    );
  }

  Widget _blob({required Offset pos, required Color color, required double size}) {
    // pos en coordonnées normalisées (0..1)
    final align = Alignment(pos.dx * 2 - 1, pos.dy * 2 - 1);
    return Align(
      alignment: align,
      child: IgnorePointer(
        ignoring: true,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color, blurRadius: 120, spreadRadius: 40)],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double t;
  final ColorScheme cs;
  final bool lightMode;
  _WavePainter(this.t, this.cs, {required this.lightMode});

  @override
  void paint(Canvas canvas, Size size) {
    final baseY = lightMode ? 0.62 : 0.60;
    final amp = lightMode ? 10.0 : 16.0;
    final k = 2 * math.pi / size.width;

    final path = Path()..moveTo(0, size.height * baseY);
    for (double x = 0; x <= size.width; x += 12) {
      final y = size.height * baseY + amp * math.sin(k * x + t * 2 * math.pi);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          cs.secondary.withOpacity(lightMode ? 0.12 : 0.18),
          cs.secondary.withOpacity(lightMode ? 0.04 : 0.08),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => old.t != t || old.lightMode != lightMode;
}