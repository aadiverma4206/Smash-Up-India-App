import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/storage/preferences_service.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/auto_fit_text.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _logoScaleAnim;
  late final Animation<double> _logoFadeAnim;
  late final Animation<double> _textFadeAnim;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _logoScaleAnim = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _logoFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.60, curve: Curves.easeIn),
      ),
    );

    _textFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.35, 0.85, curve: Curves.easeIn),
      ),
    );

    _animController.forward();

    _scheduleNavigation();
  }

  void _scheduleNavigation() async {
    // Wait for minimum splash animation duration
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      Get.find<AuthController>().checkAuthStatusAndRoute();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isDark = () {
        if (Get.isRegistered<ThemeService>()) {
          final mode = ThemeService.to.themeMode.value;
          if (mode == ThemeMode.dark) return true;
          if (mode == ThemeMode.light) return false;
        }
        if (Get.isRegistered<PreferencesService>()) {
          final saved = Get.find<PreferencesService>().getThemeMode();
          if (saved == 'dark') return true;
          if (saved == 'light') return false;
        }
        return Get.isDarkMode || Theme.of(context).brightness == Brightness.dark;
      }();

      final List<Color> bgGradientColors = isDark
          ? const [Color(0xFF07111E), Color(0xFF0B1728), Color(0xFF040912)]
          : const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)];

      final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);

      return Scaffold(
        body: Stack(
          children: [
            // 1. BACKGROUND GRADIENT (Light: Pure White, Dark: Midnight Navy/Black)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: bgGradientColors,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // 2. DOODLE WALLPAPER (Light: Emerald Green, Dark: Crisp Ice-Blue / Cyan)
            Positioned.fill(
              child: CustomPaint(
                painter: HighDensityGreenDoodlePainter(isDark: isDark),
              ),
            ),

            // 3. CENTER BRANDING LOGO & TITLE (Zero white halo or light patch in Dark Mode)
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _logoFadeAnim,
                      child: ScaleTransition(
                        scale: _logoScaleAnim,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                            boxShadow: [
                              if (isDark)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.50),
                                  blurRadius: 32,
                                  spreadRadius: 4,
                                ),
                            ],
                          ),
                          child: const AppLogoWidget(
                            height: 140,
                            fit: BoxFit.contain,
                            isHero: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeTransition(
                      opacity: _textFadeAnim,
                      child: AutoFitText(
                        'SMASH UP INDIA',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: titleColor,
                          letterSpacing: 2.2,
                          shadows: [
                            if (!isDark)
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.95),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            else
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.90),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Ultra High-Density (1500+) Organically Scattered Vector Icons Painter
class HighDensityGreenDoodlePainter extends CustomPainter {
  final bool isDark;

  HighDensityGreenDoodlePainter({required this.isDark});

  double _pseudoRandom(int a, int b) {
    final val = math.sin(a * 12.9898 + b * 78.233) * 43758.5453;
    return val - val.floor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Light Mode: Vibrant Emerald Green (#00A88F), Dark Mode: Crisp Ice-Blue/Cyan (#38BDF8)
    final strokeColor = isDark
        ? const Color(0xFF38BDF8).withValues(alpha: 0.28)
        : const Color(0xFF00A88F).withValues(alpha: 0.44);

    final linePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = strokeColor.withValues(alpha: isDark ? 0.08 : 0.06)
      ..style = PaintingStyle.fill;

    // Compact cell size ~19.5 generating ~28 cols x 55 rows = 1500+ scattered icon locations!
    const double cellSize = 19.5;
    final cols = (size.width / cellSize).ceil() + 2;
    final rows = (size.height / cellSize).ceil() + 2;

    for (int r = -1; r < rows; r++) {
      for (int c = -1; c < cols; c++) {
        final rndVal1 = _pseudoRandom(r + 17, c + 13);
        final rndVal2 = _pseudoRandom(r + 43, c + 31);
        final rndVal3 = _pseudoRandom(r + 89, c + 57);

        // Organic random rotation between -60° and +60°
        final angle = (rndVal1 - 0.5) * 2.10;
        // Scale between 0.35 and 0.70 for compact high-density icons
        final scale = 0.35 + rndVal2 * 0.35;
        // Random organic translation offsets ("idhar udhar")
        final offsetX = (rndVal3 - 0.5) * 9.5;
        final offsetY = (rndVal1 - 0.5) * 9.5;

        final baseX = c * cellSize + (r % 2 == 1 ? cellSize / 2 : 0) + offsetX;
        final baseY = r * cellSize + offsetY;

        canvas.save();
        canvas.translate(baseX, baseY);
        canvas.rotate(angle);
        canvas.scale(scale);

        final itemType =
            (r.abs() * 19 + c.abs() * 13 + (rndVal1 * 100).toInt()) % 24;

        switch (itemType) {
          case 0:
            // Calendar Badge ('24')
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 4, 18, 18),
                const Radius.circular(4),
              ),
              linePaint,
            );
            canvas.drawLine(
              const Offset(4, 10),
              const Offset(22, 10),
              linePaint,
            );
            canvas.drawLine(
              const Offset(8, 2),
              const Offset(8, 6),
              linePaint,
            );
            canvas.drawLine(
              const Offset(18, 2),
              const Offset(18, 6),
              linePaint,
            );
            break;
          case 1:
            // Bicycle
            canvas.drawCircle(const Offset(7, 18), 5.0, linePaint);
            canvas.drawCircle(const Offset(21, 18), 5.0, linePaint);
            canvas.drawLine(
              const Offset(7, 18),
              const Offset(14, 11),
              linePaint,
            );
            canvas.drawLine(
              const Offset(21, 18),
              const Offset(14, 11),
              linePaint,
            );
            canvas.drawLine(
              const Offset(14, 11),
              const Offset(21, 11),
              linePaint,
            );
            break;
          case 2:
            // Pickleball Paddle
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(5, 4, 15, 18),
                const Radius.circular(4),
              ),
              linePaint,
            );
            canvas.drawLine(
              const Offset(12, 22),
              const Offset(12, 29),
              linePaint,
            );
            break;
          case 3:
            // Padel Racket with Grid
            canvas.drawOval(
              const Rect.fromLTWH(5, 4, 15, 18),
              linePaint,
            );
            canvas.drawLine(
              const Offset(12, 22),
              const Offset(12, 29),
              linePaint,
            );
            canvas.drawLine(
              const Offset(9, 9),
              const Offset(16, 16),
              linePaint,
            );
            canvas.drawLine(
              const Offset(16, 9),
              const Offset(9, 16),
              linePaint,
            );
            break;
          case 4:
            // Ball / Pickleball with holes
            canvas.drawCircle(const Offset(14, 14), 8, linePaint);
            canvas.drawCircle(const Offset(11, 11), 1.0, fillPaint);
            canvas.drawCircle(const Offset(17, 11), 1.0, fillPaint);
            canvas.drawCircle(const Offset(14, 17), 1.0, fillPaint);
            break;
          case 5:
            // Laptop with Video Play Icon
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 4, 18, 13),
                const Radius.circular(3),
              ),
              linePaint,
            );
            canvas.drawLine(
              const Offset(1, 17),
              const Offset(25, 17),
              linePaint,
            );
            final p = Path();
            p.moveTo(11, 8);
            p.lineTo(16, 10.5);
            p.lineTo(11, 13);
            p.close();
            canvas.drawPath(p, fillPaint);
            break;
          case 6:
            // Game Controller
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 6, 20, 13),
                const Radius.circular(5),
              ),
              linePaint,
            );
            canvas.drawCircle(const Offset(9, 12), 1.8, linePaint);
            canvas.drawCircle(const Offset(18, 10), 1.0, fillPaint);
            canvas.drawCircle(const Offset(16, 14), 1.0, fillPaint);
            break;
          case 7:
            // 5-Point Star
            _drawStar(canvas, const Offset(14, 14), 5, 8, 3.5, linePaint);
            break;
          case 8:
            // Trophy
            final path = Path();
            path.moveTo(6, 4);
            path.lineTo(22, 4);
            path.lineTo(20, 15);
            path.lineTo(14, 19);
            path.lineTo(8, 15);
            path.close();
            canvas.drawPath(path, linePaint);
            canvas.drawLine(
              const Offset(14, 19),
              const Offset(14, 24),
              linePaint,
            );
            canvas.drawRect(
              const Rect.fromLTWH(9, 24, 10, 3),
              linePaint,
            );
            break;
          case 9:
            // Speech Bubble with Checkmarks
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 4, 18, 13),
                const Radius.circular(4),
              ),
              linePaint,
            );
            final bPath = Path();
            bPath.moveTo(9, 17);
            bPath.lineTo(5, 22);
            bPath.lineTo(13, 17);
            canvas.drawPath(bPath, linePaint);
            canvas.drawLine(
              const Offset(9, 10),
              const Offset(12, 13),
              linePaint,
            );
            canvas.drawLine(
              const Offset(12, 13),
              const Offset(17, 8),
              linePaint,
            );
            break;
          case 10:
            // Heart
            final hPath = Path();
            hPath.moveTo(14, 21);
            hPath.cubicTo(6, 13, 6, 7, 10, 5);
            hPath.cubicTo(13, 4, 14, 7, 14, 7);
            hPath.cubicTo(14, 7, 15, 4, 18, 5);
            hPath.cubicTo(22, 7, 22, 13, 14, 21);
            canvas.drawPath(hPath, linePaint);
            break;
          case 11:
            // Camera Lens
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 6, 18, 12),
                const Radius.circular(3),
              ),
              linePaint,
            );
            canvas.drawCircle(const Offset(13, 12), 3.0, linePaint);
            break;
          case 12:
            // Rocket
            final rPath = Path();
            rPath.moveTo(14, 2);
            rPath.quadraticBezierTo(20, 9, 18, 19);
            rPath.lineTo(10, 19);
            rPath.quadraticBezierTo(8, 9, 14, 2);
            canvas.drawPath(rPath, linePaint);
            break;
          case 13:
            // Clock / Stopwatch ('09:28')
            canvas.drawCircle(const Offset(14, 14), 7.0, linePaint);
            canvas.drawLine(
              const Offset(14, 14),
              const Offset(14, 9),
              linePaint,
            );
            canvas.drawLine(
              const Offset(14, 14),
              const Offset(18, 14),
              linePaint,
            );
            break;
          case 14:
            // Donut / Pizza Slice
            canvas.drawCircle(const Offset(14, 14), 7.5, linePaint);
            canvas.drawCircle(const Offset(14, 14), 2.8, linePaint);
            break;
          case 15:
            // Headphones
            final hpPath = Path();
            hpPath.addArc(
              Rect.fromLTWH(4, 4, 20, 20),
              math.pi,
              math.pi,
            );
            canvas.drawPath(hpPath, linePaint);
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(3, 14, 5, 10),
                const Radius.circular(2),
              ),
              fillPaint,
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(20, 14, 5, 10),
                const Radius.circular(2),
              ),
              fillPaint,
            );
            break;
          case 16:
            // Musical Note
            final nPath = Path();
            nPath.moveTo(18, 6);
            nPath.lineTo(18, 18);
            canvas.drawPath(nPath, linePaint);
            canvas.drawCircle(const Offset(14, 19), 3.5, fillPaint);
            canvas.drawLine(
              const Offset(18, 6),
              const Offset(24, 9),
              linePaint,
            );
            break;
          case 17:
            // Gold Medal
            canvas.drawCircle(const Offset(14, 16), 6.5, linePaint);
            final mPath = Path();
            mPath.moveTo(10, 4);
            mPath.lineTo(14, 10);
            mPath.lineTo(18, 4);
            canvas.drawPath(mPath, linePaint);
            break;
          case 18:
            // Sneaker / Shoe
            final sPath = Path();
            sPath.moveTo(4, 16);
            sPath.lineTo(20, 16);
            sPath.lineTo(22, 12);
            sPath.lineTo(14, 10);
            sPath.lineTo(8, 13);
            sPath.close();
            canvas.drawPath(sPath, linePaint);
            break;
          case 19:
            // Sunglasses
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(3, 10, 10, 8),
                const Radius.circular(3),
              ),
              linePaint,
            );
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(15, 10, 10, 8),
                const Radius.circular(3),
              ),
              linePaint,
            );
            canvas.drawLine(
              const Offset(13, 13),
              const Offset(15, 13),
              linePaint,
            );
            break;
          case 20:
            // Sports Water Bottle
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                const Rect.fromLTWH(8, 6, 12, 18),
                const Radius.circular(4),
              ),
              linePaint,
            );
            canvas.drawRect(
              const Rect.fromLTWH(11, 2, 6, 4),
              fillPaint,
            );
            break;
          case 21:
            // Target / Bullseye
            canvas.drawCircle(const Offset(14, 14), 8.5, linePaint);
            canvas.drawCircle(const Offset(14, 14), 5.0, linePaint);
            canvas.drawCircle(const Offset(14, 14), 2.0, fillPaint);
            break;
          case 22:
            // Badminton Shuttlecock
            final shPath = Path();
            shPath.moveTo(9, 6);
            shPath.lineTo(19, 6);
            shPath.lineTo(16, 16);
            shPath.lineTo(12, 16);
            shPath.close();
            canvas.drawPath(shPath, linePaint);
            canvas.drawCircle(const Offset(14, 19), 3.0, fillPaint);
            break;
          case 23:
          default:
            // Smiley / Face
            canvas.drawCircle(const Offset(14, 14), 8.0, linePaint);
            canvas.drawCircle(const Offset(11, 11), 1.0, fillPaint);
            canvas.drawCircle(const Offset(17, 11), 1.0, fillPaint);
            final sPath = Path();
            sPath.arcTo(
              Rect.fromCircle(center: const Offset(14, 14), radius: 4.0),
              0.2,
              2.7,
              false,
            );
            canvas.drawPath(sPath, linePaint);
            break;
        }

        // Add 2 Filler Micro Dots in gaps
        final dot1X = 26.0 + (rndVal1 * 6.0 - 3.0);
        final dot1Y = 5.0 + (rndVal2 * 6.0 - 3.0);
        final dot2X = 5.0 + (rndVal3 * 6.0 - 3.0);
        final dot2Y = 26.0 + (rndVal1 * 6.0 - 3.0);

        canvas.drawCircle(Offset(dot1X, dot1Y), 1.1, fillPaint);
        canvas.drawCircle(Offset(dot2X, dot2Y), 0.9, fillPaint);

        canvas.restore();
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, int points, double outerRadius,
      double innerRadius, Paint paint) {
    final path = Path();
    final step = math.pi / points;
    double angle = -math.pi / 2;

    for (int i = 0; i < points * 2; i++) {
      final r = (i % 2 == 0) ? outerRadius : innerRadius;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      angle += step;
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant HighDensityGreenDoodlePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
