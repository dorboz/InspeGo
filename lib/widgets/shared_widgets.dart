import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:inspego/core/app_colors.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

// Enhanced Glass Card with better blur effects
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double blurIntensity;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 28, 24, 20),
    this.radius = 20,
    this.tint,
    this.blurIntensity = 20,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    final baseBg = isDark
        ? Colors.white.withOpacity(.08)
        : Colors.white.withOpacity(.22);

    final border = isDark
        ? Colors.white.withOpacity(.25)
        : Colors.white.withOpacity(.4);

    final accentColor = tint ?? cs.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurIntensity, sigmaY: blurIntensity),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: baseBg,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border, width: 1.2),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accentColor.withOpacity(isDark ? .06 : .08),
                Colors.white.withOpacity(isDark ? .03 : .05),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : accentColor).withOpacity(isDark ? .25 : .15),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// Enhanced Halo Painter for better visual effects
class HaloPainter extends CustomPainter {
  final Color color;
  final AnimationController phase;
  
  HaloPainter({required this.color, required this.phase}) : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final t = (math.sin(phase.value * 2 * math.pi) + 1) / 2;
    final base = size.shortestSide * 0.36;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);

    // Draw multiple concentric halos
    for (int i = 0; i < 5; i++) {
      final radius = base + i * 28 + t * 10;
      final opacity = 0.08 - i * 0.012 + t * 0.025;
      paint.color = color.withOpacity(opacity.clamp(0.0, 0.1));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant HaloPainter oldDelegate) => true;
}

// Enhanced Cinematic Card with better visual hierarchy
class CinematicCard extends StatefulWidget {
  final Widget child;
  final Color borderColor;
  final Color innerBorderColor;
  final Color? cardBackground;
  final double borderRadius;

  const CinematicCard({
    super.key,
    required this.child,
    required this.borderColor,
    required this.innerBorderColor,
    this.cardBackground,
    this.borderRadius = 24,
  });

  @override
  State<CinematicCard> createState() => _CinematicCardState();
}

class _CinematicCardState extends State<CinematicCard> with SingleTickerProviderStateMixin {
  late AnimationController _halo;

  @override
  void initState() {
    super.initState();
    _halo = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _halo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Background Halo
        CustomPaint(
          painter: HaloPainter(color: cs.primary, phase: _halo),
          size: const Size(480, 480),
        ),
        
        // Main Card
        ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                color: widget.cardBackground ?? cs.surface.withOpacity(0.12),
                gradient: widget.cardBackground == null
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          cs.surface.withOpacity(0.25),
                          cs.surface.withOpacity(0.15),
                        ],
                      )
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: cs.primary.withOpacity(0.15),
                    blurRadius: 35,
                    spreadRadius: 0,
                    offset: const Offset(0, 15),
                  ),
                  BoxShadow(
                    color: cs.shadow.withOpacity(0.1),
                    blurRadius: 25,
                    spreadRadius: -8,
                    offset: const Offset(0, 0),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
              child: Stack(
                children: [
                  // Outer Border
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(widget.borderRadius),
                          border: Border.all(color: widget.borderColor, width: 1.8),
                        ),
                      ),
                    ),
                  ),
                  
                  // Inner Glow
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(widget.borderRadius - 2),
                          border: Border.all(color: widget.innerBorderColor, width: 1.2),
                          gradient: RadialGradient(
                            center: const Alignment(0.2, -0.6),
                            radius: 1.4,
                            colors: [
                              (isDark ? AppColors.blueDark : cs.primary).withOpacity(isDark ? 0.18 : 0.12),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // Content
                  widget.child,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Enhanced Neon Title with better gradient support
class NeonTitle extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final List<Color> colors;
  final TextAlign textAlign;

  const NeonTitle({
    super.key,
    required this.text,
    required this.colors,
    this.style,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
        stops: _calculateStops(colors.length),
      ).createShader(rect),
      blendMode: BlendMode.srcATop,
      child: Text(
        text,
        textAlign: textAlign,
        style: style?.copyWith(height: 1.1),
        overflow: TextOverflow.visible,
        maxLines: null,
      ),
    );
  }

  List<double> _calculateStops(int colorCount) {
    final stops = <double>[];
    final step = 1.0 / (colorCount - 1);
    for (int i = 0; i < colorCount; i++) {
      stops.add(i * step);
    }
    return stops;
  }
}

// Enhanced Text Link CTA with better animations
class TextLinkCta extends StatefulWidget {
  final String emoji;
  final String label;
  final VoidCallback? onTap;
  final Color from;
  final Color to;
  final Color disabledColor;
  final bool alignEnd;
  final double fontSize;

  const TextLinkCta({
    super.key,
    required this.emoji,
    required this.label,
    required this.onTap,
    required this.from,
    required this.to,
    required this.disabledColor,
    required this.alignEnd,
    this.fontSize = 18,
  });

  @override
  State<TextLinkCta> createState() => TextLinkCtaState();
}

class TextLinkCtaState extends State<TextLinkCta> with SingleTickerProviderStateMixin {
  late final AnimationController _hover;

  @override
  void initState() {
    super.initState();
    _hover = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      lowerBound: 0,
      upperBound: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      onEnter: (_) => _hover.forward(),
      onExit: (_) => _hover.reverse(),
      child: GestureDetector(
        onTap: enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _hover,
          builder: (_, __) {
            final t = Curves.easeOut.transform(_hover.value);
            final gradient = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color.lerp(widget.from, widget.to, 0.0)!,
                Color.lerp(widget.from, widget.to, 1.0)!,
              ],
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: widget.alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (rect) => gradient.createShader(rect),
                  blendMode: BlendMode.srcATop,
                  child: Opacity(
                    opacity: enabled ? 1.0 : 0.6,
                    child: Text(
                      '${widget.emoji}  ${widget.label}',
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (enabled)
                  Align(
                    alignment: widget.alignEnd ? Alignment.centerRight : Alignment.centerLeft,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        width: 60 + (40 * t),
                        decoration: BoxDecoration(
                          gradient: gradient,
                          boxShadow: [
                            BoxShadow(
                              color: widget.to.withOpacity(0.4 * t),
                              blurRadius: 8 + 12 * t,
                              spreadRadius: 0.8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 6),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Enhanced Glass Pill Emoji with better visual effects
class GlassPillEmoji extends StatelessWidget {
  final String emoji;
  final String? tooltip;
  final Color bg;
  final Color border;
  final Color textColor;
  final Animation<double>? appear;
  final double size;

  const GlassPillEmoji({
    super.key,
    required this.emoji,
    required this.bg,
    required this.border,
    required this.textColor,
    this.appear,
    this.tooltip,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );

    if (appear != null) {
      content = FadeTransition(opacity: appear!, child: content);
    }

    if (tooltip != null) {
      content = Tooltip(message: tooltip!, child: content);
    }

    return content;
  }
}

// Utility functions for consistent styling
Color visibleBorderColor(ColorScheme cs, bool isDark) {
  final base = cs.outlineVariant;
  final mix = Color.alphaBlend(
    cs.primary.withOpacity(isDark ? 0.5 : 0.4), 
    base.withOpacity(isDark ? 0.45 : 0.35)
  );
  return mix;
}

Color innerBorderColor(ColorScheme cs, bool isDark) {
  return cs.primary.withOpacity(isDark ? 0.35 : 0.3);
}

Color dotActiveColor(ColorScheme cs, bool isDark) {
  final hsl = HSLColor.fromColor(cs.secondary);
  final isOrangeLike = hsl.hue >= 20 && hsl.hue <= 50 && hsl.saturation > 0.25 && hsl.lightness > 0.25;
  if (!isOrangeLike) return cs.secondary;
  final fallback = isDark ? const Color(0xFF68D5FF) : const Color(0xFF2E86FF);
  return Color.alphaBlend(fallback.withOpacity(0.9), cs.primary.withOpacity(0.4));
}

// New Gradient Text Widget
class GradientText extends StatelessWidget {
  final String text;
  final Gradient gradient;
  final TextStyle? style;
  final TextAlign textAlign;

  const GradientText({
    super.key,
    required this.text,
    required this.gradient,
    this.style,
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        style: style,
        textAlign: textAlign,
      ),
    );
  }
}
