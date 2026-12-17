import 'package:flutter/material.dart';

/// Minimalist, warm-luxury editorial app emblem representing
/// focus, balance, and intentional rhythm (sun/moon/geometric harmony).
class AppEmblem extends StatelessWidget {
  const AppEmblem({
    super.key,
    this.size = 48.0,
    this.showGlow = false,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final secondary = theme.colorScheme.secondary;

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _EmblemPainter(
            primaryColor: primary,
            secondaryColor: secondary,
            showGlow: showGlow,
          ),
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.showGlow,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final bool showGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    if (showGlow) {
      final glowPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, radius * 0.85, glowPaint);
    }

    // Outer subtle boundary ring
    final ringPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius * 0.8, ringPaint);

    // Inner geometric arc (editorial sun/moon motif)
    final arcRect = Rect.fromCircle(center: center, radius: radius * 0.55);
    final arcPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, -0.5, 4.2, false, arcPaint);

    // Center focal point (brass accent dot)
    final dotPaint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.22, dotPaint);

    // Core alignment tick
    final tickPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 0.65),
      Offset(center.dx, center.dy - radius * 0.45),
      tickPaint,
    );
  }

  @override
  bool shouldRepaint(_EmblemPainter oldDelegate) =>
      primaryColor != oldDelegate.primaryColor ||
      secondaryColor != oldDelegate.secondaryColor ||
      showGlow != oldDelegate.showGlow;
}
