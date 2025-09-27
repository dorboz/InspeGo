// lib/screens/home/tabs/meeting/widget/floating_points_widget.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import 'package:inspego/Core/app_colors.dart';

class FloatingPointsWidget extends StatefulWidget {
  const FloatingPointsWidget({Key? key}) : super(key: key);

  @override
  _FloatingPointsWidgetState createState() => _FloatingPointsWidgetState();
}

class _FloatingPointsWidgetState extends State<FloatingPointsWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final List<Offset> _points;
  late final List<double> _velX, _velY, _sizes;
  final Random _random = Random();
  static const int _pointCount = 50;

  bool _initialized = false; // تتبع إذا تم تهيئة النقاط

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )
      ..addListener(() => setState(() {}))
      ..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // تهيئة النقاط مرة واحدة فقط
    if (!_initialized) {
      _initialized = true;
      _initPoints();
    }
  }

  void _initPoints() {
    final binding = WidgetsBinding.instance;
    final physicalSize = binding.platformDispatcher.views.first.physicalSize;
    final devicePixelRatio = binding.platformDispatcher.views.first.devicePixelRatio;
    final width = physicalSize.width / devicePixelRatio;
    final height = physicalSize.height / devicePixelRatio;

    // تهيئة النقاط فقط إذا لم يتم تهيئتها
    _points = List.generate(
      _pointCount,
      (_) => Offset(
        _random.nextDouble() * width,
        _random.nextDouble() * height,
      ),
    );
    _velX = List.generate(_pointCount, (_) => (_random.nextDouble() - 0.5) * 2);
    _velY = List.generate(_pointCount, (_) => (_random.nextDouble() - 0.5) * 2);
    _sizes = List.generate(_pointCount, (_) => _random.nextDouble() * 3 + 1);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: MediaQuery.of(context).size,
      painter: _FloatingPointsPainter(
        progress: _controller.value,
        points: _points,
        velocitiesX: _velX,
        velocitiesY: _velY,
        sizes: _sizes,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    // إعادة تهيئة النقاط عند تغيير حجم الشاشة
    final binding = WidgetsBinding.instance;
    final physicalSize = binding.platformDispatcher.views.first.physicalSize;
    final devicePixelRatio = binding.platformDispatcher.views.first.devicePixelRatio;
    final width = physicalSize.width / devicePixelRatio;
    final height = physicalSize.height / devicePixelRatio;

    for (int i = 0; i < _points.length; i++) {
      // إعادة وضع النقاط داخل الأبعاد الجديدة
      double dx = _points[i].dx.clamp(0, width);
      double dy = _points[i].dy.clamp(0, height);
      _points[i] = Offset(dx, dy);
    }
  }
}

class _FloatingPointsPainter extends CustomPainter {
  final double progress;
  final List<Offset> points;
  final List<double> velocitiesX;
  final List<double> velocitiesY;
  final List<double> sizes;

  _FloatingPointsPainter({
    required this.progress,
    required this.points,
    required this.velocitiesX,
    required this.velocitiesY,
    required this.sizes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintPoint = Paint()
      ..style = PaintingStyle.fill
      ..color = AppColors.accentColor.withOpacity(0.7);

    final paintGlow = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..color = AppColors.accentColor.withOpacity(0.3);

    for (int i = 0; i < points.length; i++) {
      double x = points[i].dx + velocitiesX[i] * sin(progress * 2 * pi);
      double y = points[i].dy + velocitiesY[i] * cos(progress * 2 * pi);

      if (x < 0) x += size.width;
      if (x > size.width) x -= size.width;
      if (y < 0) y += size.height;
      if (y > size.height) y -= size.height;

      points[i] = Offset(x, y);

      final double pulse = 1 + sin(progress * 4 * pi + i) * 0.2;

      canvas.drawCircle(points[i], sizes[i] * pulse * 1.5, paintGlow);
      canvas.drawCircle(points[i], sizes[i] * pulse, paintPoint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingPointsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}