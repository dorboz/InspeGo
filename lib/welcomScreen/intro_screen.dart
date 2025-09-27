import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/welcomScreen/service/intro_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final PageController _pc;
  late final AnimationController _pulseCtrl;
  late final AnimationController _haloCtrl;
  late final AnimationController _logoIntroCtrl; // logo “allumé”

  int _index = 0;

  final List<_SlideData> _slides = const [
    _SlideData(
      kickerKey: 'slide_1_kicker',
      titleKey: 'slide_1_title',
      subtitleKey: 'slide_1_subtitle',
      emoji: '🚀',
      featureKeys: [
        'slide_1_feature_1',
        'slide_1_feature_2',
        'slide_1_feature_3',
      ],
    ),
    _SlideData(
      kickerKey: 'slide_2_kicker',
      titleKey: 'slide_2_title',
      subtitleKey: 'slide_2_subtitle',
      emoji: '🔔',
      featureKeys: [
        'slide_2_feature_1',
        'slide_2_feature_2',
        'slide_2_feature_3',
      ],
    ),
    _SlideData(
      kickerKey: 'slide_3_kicker',
      titleKey: 'slide_3_title',
      subtitleKey: 'slide_3_subtitle',
      emoji: '📚',
      featureKeys: [
        'slide_3_feature_1',
        'slide_3_feature_2',
        'slide_3_feature_3',
      ],
    ),
  ];

  // Parallaxe gestuelle
  double _tiltX = 0, _tiltY = 0;

  @override
  void initState() {
    super.initState();
    _pc = PageController();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _logoIntroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    Future.delayed(
      const Duration(milliseconds: 180),
      () => _logoIntroCtrl.forward(),
    );
  }

  @override
  void dispose() {
    _pc.dispose();
    _pulseCtrl.dispose();
    _haloCtrl.dispose();
    _logoIntroCtrl.dispose();
    super.dispose();
  }

  void _goNext() async {
    HapticFeedback.lightImpact();
    if (_index < _slides.length - 1) {
      await _pc.nextPage(
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOutCubicEmphasized,
      );
    } else {
      // 🔹 نحط seen = true
      await IntroService.setSeen();
      Get.offAllNamed(AppRoutes.welcome);
    }
  }

  void _goPrev() async {
    HapticFeedback.selectionClick();
    if (_index > 0) {
      await _pc.previousPage(
        duration: const Duration(milliseconds: 780),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    return Obx(() {
      final mode = themeCtrl.mode.value;
      final platformDark =
          MediaQuery.of(context).platformBrightness == Brightness.dark;
      final isDark =
          (mode == ThemeMode.dark) ||
          (mode == ThemeMode.system && platformDark);
      final cs = Theme.of(context).colorScheme;
      final tt = Theme.of(context).textTheme;

      return Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 24), // More space
                _TopBar(isDark: isDark, colorScheme: cs),

                Expanded(
                  child: Listener(
                    onPointerMove: (e) {
                      final size = MediaQuery.of(context).size;
                      final dx = (e.position.dx / size.width) - 0.5;
                      final dy = (e.position.dy / size.height) - 0.5;
                      setState(() {
                        _tiltX = (dy * -10).clamp(-6, 6);
                        _tiltY = (dx * 12).clamp(-10, 10);
                      });
                    },
                    onPointerUp: (_) => setState(() {
                      _tiltX = 0;
                      _tiltY = 0;
                    }),
                    child: AnimatedBuilder(
                      animation: _pc,
                      builder: (context, _) {
                        return PageView.builder(
                          controller: _pc,
                          itemCount: _slides.length,
                          onPageChanged: (i) => setState(() => _index = i),
                          itemBuilder: (context, i) {
                            double page = _index.toDouble();
                            try {
                              if (_pc.hasClients &&
                                  _pc.position.haveDimensions) {
                                page = _pc.page ?? _pc.initialPage.toDouble();
                              }
                            } catch (_) {}
                            final delta = (i - page);

                            // Effet coverflow plus LENT (lecture visuelle)
                            final rotY = delta.clamp(-1, 1) * 0.55;
                            final translateX = delta * 28;
                            final scale = (1 - (delta.abs() * 0.06)).clamp(
                              0.92,
                              1.0,
                            );
                            final opacity = (1 - (delta.abs() * 0.48)).clamp(
                              0.0,
                              1.0,
                            );

                            return Center(
                              child: Transform(
                                alignment: Alignment.center,
                                transform: _tilt3D(_tiltX, _tiltY)
                                  ..multiply(
                                    Matrix4.identity()
                                      ..translate(translateX)
                                      ..setEntry(3, 2, 0.0012)
                                      ..rotateY(rotY),
                                  ),
                                child: Opacity(
                                  opacity: opacity,
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 16,
                                      ),
                                      child: CinematicCard(
                                        borderColor: visibleBorderColor(
                                          cs,
                                          isDark,
                                        ),
                                        innerBorderColor: innerBorderColor(
                                          cs,
                                          isDark,
                                        ),
                                        cardBackground: isDark
                                            ? const Color(0xFF1C3A55)
                                            : null,
                                        child: _SlideContent(
                                          data: _slides[i],
                                          pulse: _pulseCtrl,
                                          delta: delta,
                                          logoIntro: i == 0
                                              ? _logoIntroCtrl
                                              : null,
                                          tt: tt,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),

                // NAV DOTS (jamais orange) — _GlowDots avec couleur active calculée
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
                  child: _GlowDots(
                    count: _slides.length,
                    index: _index,
                    onTap: (i) async {
                      HapticFeedback.selectionClick();
                      await _pc.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeInOutCubic,
                      );
                    },
                    active: dotActiveColor(cs, isDark), // <- anti-orange
                    inactive: cs.onBackground.withOpacity(0.22),
                  ),
                ),

                // CTA bas — liens texte premium (sans fond)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_index > 0)
                        TextLinkCta(
                          emoji: '⬅️',
                          label: 'previous'.tr,
                          onTap: _goPrev,
                          from: cs.tertiary,
                          to: cs.primary,
                          disabledColor: cs.onBackground.withOpacity(0.38),
                          alignEnd: false,
                          fontSize: 20, // Larger to match
                        )
                      else
                        const SizedBox(width: 0),
                      TextLinkCta(
                        emoji: _index == _slides.length - 1 ? '🚀' : '➡️',
                        label: _index == _slides.length - 1
                            ? 'start'.tr
                            : 'next'.tr,
                        onTap: _goNext,
                        from: cs.primary,
                        to: cs.secondary,
                        disabledColor: cs.onBackground.withOpacity(0.38),
                        alignEnd: true,
                        fontSize: 20, // Larger to match
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Matrix4 _tilt3D(double xDeg, double yDeg) {
    return Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateX(xDeg * math.pi / 180)
      ..rotateY(yDeg * math.pi / 180);
  }
}

/* =============================== DATA MODEL =============================== */

class _SlideData {
  final String kickerKey;
  final String titleKey;
  final String subtitleKey;
  final String emoji;
  final List<String> featureKeys;
  const _SlideData({
    required this.kickerKey,
    required this.titleKey,
    required this.subtitleKey,
    required this.emoji,
    required this.featureKeys,
  });
}

/* ============================== UI COMPONENTS ============================ */

class _SlideContent extends StatelessWidget {
  final _SlideData data;
  final AnimationController pulse;
  final double delta;
  final AnimationController? logoIntro;
  final TextTheme tt;

  const _SlideContent({
    required this.data,
    required this.pulse,
    required this.delta,
    this.logoIntro,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final logoParallax = Offset(-delta * 12, delta * 7);
    final textParallax = Offset(delta * 9, -delta * 4);
    final chipsParallax = Offset(delta * -7, delta * 6);

    final subtitleColor = cs.onBackground.withOpacity(0.88);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              MediaQuery.of(context).size.height *
              0.6, // Ensure minimum height but allow scroll if needed
        ),
        child: IntrinsicHeight(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: logoParallax,
                child: Hero(
                  tag: 'inspego-logo',
                  child: AnimatedBuilder(
                    animation: logoIntro ?? pulse,
                    builder: (_, __) {
                      final t = logoIntro != null
                          ? Curves.easeOutBack.transform(logoIntro!.value)
                          : 1.0;
                      final glow = logoIntro != null
                          ? (0.25 + 0.45 * logoIntro!.value)
                          : 0.0;
                      return Opacity(
                        opacity: logoIntro != null
                            ? (0.6 + 0.4 * logoIntro!.value)
                            : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            boxShadow: [
                              if (logoIntro != null)
                                BoxShadow(
                                  color: cs.primary.withOpacity(0.35 * glow),
                                  blurRadius: 28 * glow,
                                  spreadRadius: 2 * glow,
                                ),
                            ],
                          ),
                          child: Transform.scale(
                            scale: logoIntro != null ? (0.88 + 0.12 * t) : 1.0,
                            child: const BrandLogo(
                              size: 140,
                              padding: 10,
                            ), // Reduced size
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6), // Further reduced

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Kicker(text: data.kickerKey.tr, color: cs.primary),
                  const SizedBox(width: 10),
                  _BouncyEmoji(emoji: data.emoji, pulse: pulse),
                ],
              ),
              const SizedBox(height: 6), // Further reduced

              Transform.translate(
                offset: textParallax,
                child: NeonTitle(
                  text: data.titleKey.tr,
                  colors: [cs.primary, cs.secondary],
                  textAlign: TextAlign.center,
                  style: tt.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 0.98,
                    letterSpacing: -0.5,
                    fontSize: 28, // Further reduced
                  ),
                ),
              ),
              const SizedBox(height: 4), // Further reduced

              Transform.translate(
                offset: textParallax / 2,
                child: Text(
                  data.subtitleKey.tr,
                  textAlign: TextAlign.center,
                  style: tt.bodyLarge?.copyWith(
                    color: subtitleColor,
                    height: 1.35,
                    fontSize: 16, // Further reduced
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(height: 6), // Further reduced

              Transform.translate(
                offset: chipsParallax,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8, // Reduced
                  runSpacing: 4, // Further reduced
                  children: [
                    for (final f in data.featureKeys)
                      _FeatureChip(text: f.tr, accent: cs.secondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ------------------------------ Subparts ------------------------------ */

class _Kicker extends StatelessWidget {
  final String text;
  final Color color;
  const _Kicker({required this.text, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.30), width: 1.2),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          fontSize: 11.5,
        ),
      ),
    );
  }
}

class _BouncyEmoji extends StatelessWidget {
  final String emoji;
  final AnimationController pulse;
  const _BouncyEmoji({required this.emoji, required this.pulse});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (_, __) {
        final t = (math.sin(pulse.value * 2 * math.pi) + 1) / 2; // 0..1
        final scale = 0.95 + t * 0.08;
        return Transform.scale(
          scale: scale,
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 26),
          ), // Slightly reduced
        );
      },
    );
  }
}

class _FeatureChip extends StatefulWidget {
  final String text;
  final Color accent;
  const _FeatureChip({required this.text, required this.accent});
  @override
  State<_FeatureChip> createState() => _FeatureChipState();
}

class _FeatureChipState extends State<_FeatureChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    lowerBound: 0.0,
    upperBound: 0.08,
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return MouseRegion(
      onEnter: (_) => _ctrl.forward(),
      onExit: (_) => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final scale = 1 + _ctrl.value;
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ), // Reduced padding
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: cs.surface.withOpacity(0.14),
                border: Border.all(
                  color: innerBorderColor(
                    cs,
                    Theme.of(context).brightness == Brightness.dark,
                  ),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.accent.withOpacity(0.20),
                    blurRadius: 16 * _ctrl.value + 0.1,
                    spreadRadius: 0.6 * _ctrl.value,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '✅',
                    style: TextStyle(fontSize: 12, color: widget.accent),
                  ), // Reduced
                  const SizedBox(width: 6), // Reduced
                  Flexible(
                    child: Text(
                      widget.text,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ), // Reduced
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/* ---------------------- Glow Dots (no orange) ---------------------- */

class _GlowDots extends StatelessWidget {
  final int count;
  final int index;
  final void Function(int) onTap;
  final Color active;
  final Color inactive;

  const _GlowDots({
    required this.count,
    required this.index,
    required this.onTap,
    required this.active,
    required this.inactive,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == index;
        return GestureDetector(
          onTap: () => onTap(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            height: 10,
            width: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? active.withOpacity(0.95) : inactive,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: active.withOpacity(0.38),
                        blurRadius: 14,
                        spreadRadius: 1.2,
                      ),
                    ]
                  : null,
              border: Border.all(
                color: isActive
                    ? active.withOpacity(0.9)
                    : inactive.withOpacity(0.7),
                width: 1.2,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// Enhanced Top Bar with Glass Pill Emoji (reused from Welcome)
class _TopBar extends StatelessWidget {
  final bool isDark;
  final ColorScheme colorScheme;

  const _TopBar({required this.isDark, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Dark/Light Mode
          GestureDetector(
            onTap: () => themeCtrl.toggle(),
            child: GlassPillEmoji(
              emoji: isDark ? '☀️' : '🌙',
              tooltip: isDark ? 'switch_to_light'.tr : 'switch_to_dark'.tr,
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),

          // Language Picker
          PopupMenuButton<Locale>(
            tooltip: langCtrl.getCurrentLanguageName(),
            onSelected: (locale) => langCtrl.updateLocale(locale),
            itemBuilder: (_) => langCtrl.supportedLocales.map((locale) {
              return PopupMenuItem<Locale>(
                value: locale,
                child: Text(
                  '${langCtrl.getLanguageEmoji(locale)}  ${langCtrl.getLanguageName(locale)}',
                  style: TextStyle(fontSize: 18),
                ),
              );
            }).toList(),
            child: GlassPillEmoji(
              emoji: langCtrl.getCurrentLanguageEmoji(),
              tooltip: langCtrl.getCurrentLanguageName(),
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
