import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

/// Original, scalable illustration of a route and its endpoints.
class RouteIllustration extends StatelessWidget {
  const RouteIllustration({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: const _RoutePainter(),
          child: const SizedBox.expand(),
        ),
      );
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppTheme.lavender);
    final grid = Paint()
      ..color = const Color(0xFFD3CCE8)
      ..strokeWidth = 1;
    for (var x = 0.0; x < w; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
    }
    for (var y = 0.0; y < h; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
    final path = Path()
      ..moveTo(w * .19, h * .73)
      ..cubicTo(w * .48, h * .73, w * .27, h * .25, w * .55, h * .30)
      ..cubicTo(w * .75, h * .34, w * .57, h * .67, w * .81, h * .52);
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..strokeCap = StrokeCap.round);
    canvas.drawPath(
        path,
        Paint()
          ..color = AppTheme.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    for (final point in [Offset(w * .19, h * .73), Offset(w * .81, h * .52)]) {
      canvas.drawCircle(
          point, math.min(w, h) * .055, Paint()..color = AppTheme.ink);
      canvas.drawCircle(
          point, math.min(w, h) * .021, Paint()..color = Colors.white);
    }
    final center = Offset(w * .53, h * .30);
    canvas.drawCircle(
        center, math.min(w, h) * .105, Paint()..color = AppTheme.mint);
    final icon = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
            text: String.fromCharCode(Icons.local_shipping.codePoint),
            style: TextStyle(
                fontFamily: Icons.local_shipping.fontFamily,
                package: Icons.local_shipping.fontPackage,
                fontSize: math.min(w, h) * .105,
                color: AppTheme.ink)));
    icon.layout();
    icon.paint(canvas, center - Offset(icon.width / 2, icon.height / 2));
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) => false;
}
