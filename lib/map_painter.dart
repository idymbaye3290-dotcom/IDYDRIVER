import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Fond de ville sombre (îlots + avenues dorées).
void paintCityBackground(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final rect = Offset.zero & size;

  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF14151D), Color(0xFF0B0B0F)],
      ).createShader(rect),
  );

  final block = Paint()..color = const Color(0xFF1A1C26);
  const cell = 58.0;
  const gap = 16.0;
  int i = 0;
  for (double x = -20; x < w; x += cell + gap) {
    int j = 0;
    for (double y = 70; y < h * 0.75; y += cell + gap) {
      final k = (i * 7 + j * 13) % 5;
      final bw = cell * (0.72 + 0.07 * k);
      final bh = cell * (0.78 + 0.05 * ((i + j * 3) % 5));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, bw, bh),
          const Radius.circular(10),
        ),
        block,
      );
      j++;
    }
    i++;
  }

  final avenue = Paint()
    ..color = AppColors.gold.withOpacity(0.10)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..strokeCap = StrokeCap.round;
  canvas.drawPath(
    Path()
      ..moveTo(-20, h * 0.30)
      ..quadraticBezierTo(w * 0.5, h * 0.18, w + 20, h * 0.34),
    avenue,
  );
  canvas.drawPath(
    Path()
      ..moveTo(w * 0.12, 60)
      ..quadraticBezierTo(w * 0.40, h * 0.30, w * 0.34, h * 0.70),
    avenue,
  );
}

/// Petite étiquette arrondie posée sur la carte.
void paintTag(Canvas canvas, Offset center, String text) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: 180);

  final r = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: tp.width + 22, height: tp.height + 12),
    const Radius.circular(12),
  );
  canvas.drawRRect(r, Paint()..color = const Color(0xE6181A22));
  canvas.drawRRect(
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.gold.withOpacity(0.5),
  );
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}

/// Carte du chauffeur : sa position, et si besoin l'itinéraire
/// (chauffeur → client → destination).
class DriverMapPainter extends CustomPainter {
  DriverMapPainter({
    required this.pulse,
    this.move,
    this.online = true,
    this.showRoute = false,
    this.pickupLabel = 'Client',
    this.destLabel = '',
  }) : super(repaint: move == null ? pulse : Listenable.merge([pulse, move]));

  final Animation<double> pulse;

  /// 0 → 0.5 : trajet vers le client ; 0.5 → 1 : trajet client → destination.
  final Animation<double>? move;
  final bool online;
  final bool showRoute;
  final String pickupLabel;
  final String destLabel;

  void _stroke(Canvas canvas, Path path, double width, Color color,
      {double blur = 0}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (blur > 0) {
      paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    }
    canvas.drawPath(path, paint);
  }

  void _rings(Canvas canvas, Offset c, Color color) {
    for (int n = 0; n < 3; n++) {
      final p = (pulse.value * 3 + n / 3) % 1.0;
      canvas.drawCircle(
        c,
        10 + 38 * p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withOpacity((1 - p) * 0.40),
      );
      canvas.drawCircle(
        c,
        10 + 38 * p,
        Paint()..color = color.withOpacity((1 - p) * 0.06),
      );
    }
  }

  void _car(Canvas canvas, Offset pos, double angle, bool active) {
    final body = active ? AppColors.goldLight : const Color(0xFF5A5A66);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);
    if (active) {
      canvas.drawCircle(
        Offset.zero,
        26,
        Paint()
          ..color = AppColors.gold.withOpacity(0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-15, -8.5, 30, 17),
        const Radius.circular(5),
      ),
      Paint()..color = body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, -6.5, 12, 13),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF14151D),
    );
    canvas.drawCircle(const Offset(13, -5), 1.8, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(13, 5), 1.8, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    paintCityBackground(canvas, size);

    final s = Offset(w * 0.74, h * 0.45);
    final a = Offset(w * 0.22, h * 0.40);
    final b = Offset(w * 0.78, h * 0.29);

    final p1 = Path()
      ..moveTo(s.dx, s.dy)
      ..cubicTo(w * 0.62, h * 0.47, w * 0.40, h * 0.46, a.dx, a.dy);
    final p2 = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(w * 0.40, h * 0.37, w * 0.52, h * 0.31, w * 0.62, h * 0.33)
      ..quadraticBezierTo(w * 0.70, h * 0.34, b.dx, b.dy);

    Offset carPos;
    double carAngle;

    if (showRoute) {
      final m1 = p1.computeMetrics().first;
      final m2 = p2.computeMetrics().first;
      final t = move?.value ?? 0.0;
      final approach = t < 0.5;
      final prog1 =
          Curves.easeInOut.transform((t / 0.5).clamp(0.0, 1.0).toDouble());
      final prog2 =
          Curves.easeInOut.transform(((t - 0.5) / 0.5).clamp(0.0, 1.0).toDouble());

      _stroke(canvas, p1, 3, AppColors.gold.withOpacity(0.15));
      _stroke(canvas, p2, 3, AppColors.gold.withOpacity(0.15));

      final active = approach
          ? m1.extractPath(m1.length * prog1, m1.length)
          : m2.extractPath(m2.length * prog2, m2.length);
      _stroke(canvas, active, 12, AppColors.gold.withOpacity(0.25), blur: 9);
      _stroke(canvas, active, 4, AppColors.goldLight);

      // Client
      if (approach) _rings(canvas, a, AppColors.gold);
      canvas.drawCircle(a, 9, Paint()..color = AppColors.gold);
      canvas.drawCircle(a, 5.5, Paint()..color = Colors.white);

      // Destination
      if (!approach) _rings(canvas, b, AppColors.gold);
      canvas.drawCircle(
        b,
        20,
        Paint()
          ..color = AppColors.gold.withOpacity(0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(b, 11, Paint()..color = AppColors.gold);
      canvas.drawCircle(b, 4.5, Paint()..color = const Color(0xFF0B0B0F));

      paintTag(canvas, Offset(a.dx, a.dy - 36), pickupLabel);
      if (destLabel.isNotEmpty) {
        paintTag(canvas, Offset(b.dx, b.dy - 34), destLabel);
      }

      final tan = approach
          ? m1.getTangentForOffset(m1.length * prog1)
          : m2.getTangentForOffset(m2.length * prog2);
      carPos = tan?.position ?? s;
      carAngle = tan == null ? 0.0 : math.atan2(tan.vector.dy, tan.vector.dx);
    } else {
      carPos = Offset(w * 0.5, h * 0.40);
      carAngle = -0.4;
      if (online) _rings(canvas, carPos, AppColors.green);
    }

    _car(canvas, carPos, carAngle, online);

    // Voile sous l'en-tête
    final veil = Rect.fromLTWH(0, 0, w, 200);
    canvas.drawRect(
      veil,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.bg.withOpacity(0.92),
            AppColors.bg.withOpacity(0.0),
          ],
        ).createShader(veil),
    );
  }

  @override
  bool shouldRepaint(covariant DriverMapPainter oldDelegate) =>
      oldDelegate.pulse != pulse ||
      oldDelegate.move != move ||
      oldDelegate.online != online ||
      oldDelegate.showRoute != showRoute ||
      oldDelegate.pickupLabel != pickupLabel ||
      oldDelegate.destLabel != destLabel;
}
