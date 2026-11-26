import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/atmosphere.dart';

class AtmosphericCanvas extends StatefulWidget {
  final Atmosphere atmosphere;
  final double audioLevel;

  const AtmosphericCanvas({
    super.key,
    required this.atmosphere,
    required this.audioLevel,
  });

  @override
  State<AtmosphericCanvas> createState() => _AtmosphericCanvasState();
}

class _AtmosphericCanvasState extends State<AtmosphericCanvas>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _timeNotifier = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _timeNotifier.value = elapsed.inMicroseconds / 1000000.0;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _timeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _AtmospherePainter(
          atmosphere: widget.atmosphere,
          audioLevel: widget.audioLevel,
          timeListenable: _timeNotifier,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  final Atmosphere atmosphere;
  final double audioLevel;
  final ValueNotifier<double> timeListenable;

  _AtmospherePainter({
    required this.atmosphere,
    required this.audioLevel,
    required this.timeListenable,
  }) : super(repaint: timeListenable);

  double _fract(double x) => x - x.floorToDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final t = timeListenable.value;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.35, -1.0),
          end: const Alignment(0.45, 1.0),
          stops: const [0.0, 0.48, 1.0],
          colors: [
            Color.lerp(atmosphere.baseTop, Colors.black, 0.22)!,
            atmosphere.baseMid,
            Color.lerp(atmosphere.baseBottom, Colors.black, 0.28)!,
          ],
        ).createShader(rect),
    );

    final breath = 1.0 + math.sin(t * 0.38) * 0.06 + audioLevel * 0.16;

    final p1 = Offset(
      size.width * (0.24 + 0.14 * math.sin(t * 0.12)),
      size.height * (0.22 + 0.08 * math.cos(t * 0.09)),
    );
    final r1 = math.max(size.width, size.height) * 0.58 * breath;
    canvas.drawCircle(
      p1,
      r1,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.45, 1.0],
          colors: [
            atmosphere.glowColor.withValues(alpha: (0.34 + audioLevel * 0.12).clamp(0.0, 0.65)),
            atmosphere.glowColor.withValues(alpha: 0.09),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: p1, radius: r1)),
    );

    final p2 = Offset(
      size.width * (0.80 + 0.10 * math.cos(t * 0.11)),
      size.height * (0.76 + 0.09 * math.sin(t * 0.13)),
    );
    final r2 = math.max(size.width, size.height) * 0.50;
    canvas.drawCircle(
      p2,
      r2,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.42, 1.0],
          colors: [
            atmosphere.secondaryAccent.withValues(alpha: 0.26),
            atmosphere.secondaryAccent.withValues(alpha: 0.06),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: p2, radius: r2)),
    );

    _drawVolumetricRays(canvas, size, t);

    switch (atmosphere.id) {
      case AtmosphereId.kyotoRain:
        _drawKyotoRain(canvas, size, t);
      case AtmosphereId.alpineDawn:
        _drawAlpineDawn(canvas, size, t);
      case AtmosphereId.midnightCabin:
        _drawMidnightCabin(canvas, size, t);
      case AtmosphereId.nordicCoast:
        _drawNordicCoast(canvas, size, t);
      case AtmosphereId.orbitalDrift:
        _drawOrbitalDrift(canvas, size, t);
    }

    final grainPaint = Paint();
    for (int i = 0; i < 42; i++) {
      final fi = i.toDouble();
      final gx = _fract(math.sin(fi * 91.3 + 17.1) * 43758.5) * size.width;
      final gy = _fract(math.sin(fi * 271.7 + 41.9) * 29182.3) * size.height;
      final shimmer = 0.015 + 0.025 * (0.5 + 0.5 * math.sin(t * 0.6 + fi * 1.7));
      grainPaint.color = Colors.white.withValues(alpha: shimmer);
      canvas.drawCircle(Offset(gx, gy), 0.9, grainPaint);
    }

    final vigR = math.sqrt(size.width * size.width + size.height * size.height) * 0.62;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.38, 1.0],
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.46)],
        ).createShader(Rect.fromCircle(center: rect.center, radius: vigR)),
    );
  }

  void _drawVolumetricRays(Canvas canvas, Size size, double t) {
    canvas.save();
    for (int i = 0; i < 3; i++) {
      final fi = i.toDouble();
      final drift = math.sin(t * (0.12 + fi * 0.04) + fi * 2.1) * 32.0;
      final topX = size.width * (0.18 + fi * 0.30) + drift;
      final rayWidth = size.width * (0.18 + fi * 0.04);
      final path = Path()
        ..moveTo(topX, -20)
        ..lineTo(topX + rayWidth, -20)
        ..lineTo(topX + rayWidth * 1.65 - size.width * 0.18, size.height * 0.82)
        ..lineTo(topX - size.width * 0.18, size.height * 0.82)
        ..close();

      final alpha = (0.032 + 0.016 * math.sin(t * 0.25 + fi * 1.8));
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              atmosphere.accent.withValues(alpha: alpha),
              atmosphere.secondaryAccent.withValues(alpha: alpha * 0.4),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.82)),
      );
    }
    canvas.restore();
  }

  void _drawKyotoRain(Canvas canvas, Size size, double t) {
    for (int i = 0; i < 5; i++) {
      final fi = i.toDouble();
      final bx = size.width * (0.12 + _fract(math.sin(fi * 53.7) * 9123.1) * 0.76);
      final by = size.height * (0.64 + _fract(math.sin(fi * 137.1) * 7312.9) * 0.28);
      final br = 26.0 + _fract(fi * 0.43) * 38.0;
      final pulse = 0.75 + 0.25 * math.sin(t * 0.55 + fi * 1.9);
      canvas.drawCircle(
        Offset(bx, by),
        br,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
          ..color = (i.isEven ? atmosphere.secondaryAccent : atmosphere.accent)
              .withValues(alpha: 0.085 * pulse),
      );
    }

    for (int i = 0; i < 48; i++) {
      final fi = i.toDouble();
      final s1 = _fract(math.sin(fi * 127.1 + 311.7) * 43758.5453);
      final s2 = _fract(math.sin(fi * 269.5 + 183.3) * 43758.5453);
      final depth = 0.40 + 0.60 * _fract(math.sin(fi * 419.2) * 19381.1);
      final speed = 250.0 * depth + 100.0;
      final prog = _fract(s2 + (t * speed) / math.max(440.0, size.height + 140.0));
      final y = prog * (size.height + 140.0) - 70.0;
      final x = (s1 * (size.width + 120.0) - 60.0) - prog * 38.0;
      final len = 20.0 + 34.0 * depth;
      final start = Offset(x, y);
      final end = Offset(x - len * 0.11, y + len);

      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.65 + 0.55 * depth
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              atmosphere.accent.withValues(alpha: 0.05 + 0.16 * depth),
              Colors.white.withValues(alpha: 0.08 + 0.18 * depth),
            ],
          ).createShader(Rect.fromPoints(start, end)),
      );
    }

    final ringPaint = Paint()..style = PaintingStyle.stroke;
    for (int i = 0; i < 5; i++) {
      final fi = i.toDouble();
      final cycle = _fract(t * 0.16 + fi * 0.2);
      final rx = _fract(math.sin(fi * 73.1 + (t * 0.16 + fi * 0.2).floorToDouble() * 19.7) * 43758.5) * size.width;
      final ry = (0.60 + 0.30 * _fract(math.sin(fi * 191.3) * 19231.2)) * size.height;
      final r = 5.0 + cycle * 42.0;
      final alpha = math.sin(cycle * math.pi) * 0.14;
      ringPaint
        ..color = atmosphere.accent.withValues(alpha: alpha)
        ..strokeWidth = 0.85;
      canvas.drawOval(Rect.fromCenter(center: Offset(rx, ry), width: r * 2, height: r * 0.82), ringPaint);
    }
  }

  void _drawAlpineDawn(Canvas canvas, Size size, double t) {
    final hRect = Rect.fromLTWH(0, size.height * 0.36, size.width, size.height * 0.58);
    canvas.drawRect(
      hRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            atmosphere.accent.withValues(alpha: 0.20),
            atmosphere.secondaryAccent.withValues(alpha: 0.10),
            Colors.transparent,
          ],
        ).createShader(hRect),
    );

    for (int i = 0; i < 36; i++) {
      final fi = i.toDouble();
      final sx = _fract(math.sin(fi * 91.7) * 43758.5);
      final sy = _fract(math.sin(fi * 213.3) * 29182.1);
      final dx = _fract(sx + t * (0.007 + 0.005 * _fract(fi * 0.37)));
      final y = (1.0 - _fract(sy + t * (0.011 + 0.008 * _fract(fi * 0.61)))) * size.height;
      final x = dx * size.width + math.sin(t * 0.65 + fi) * 16.0;
      final r = 1.0 + 2.2 * _fract(math.sin(fi * 47.2) * 8192.4);
      final tw = 0.25 + 0.65 * (0.5 + 0.5 * math.sin(t * 1.2 + fi * 2.1));
      canvas.drawCircle(
        Offset(x, y),
        r * 2.6,
        Paint()..color = atmosphere.accent.withValues(alpha: tw * 0.14),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: tw * 0.58),
      );
    }
  }

  void _drawMidnightCabin(Canvas canvas, Size size, double t) {
    final flicker = 0.86 + 0.14 * math.sin(t * 2.2 + math.sin(t * 4.8)) + audioLevel * 0.20;
    final c = Offset(size.width * 0.5, size.height * 1.04);
    final rad = math.max(size.width, size.height) * 0.62;
    canvas.drawCircle(
      c,
      rad,
      Paint()
        ..shader = RadialGradient(
          colors: [
            atmosphere.glowColor.withValues(alpha: (0.40 * flicker).clamp(0.0, 0.72)),
            atmosphere.accent.withValues(alpha: (0.14 * flicker).clamp(0.0, 0.5)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: rad)),
    );

    for (int i = 0; i < 34; i++) {
      final fi = i.toDouble();
      final sx = _fract(math.sin(fi * 141.3) * 43758.5);
      final speed = 0.04 + 0.055 * _fract(math.sin(fi * 83.7) * 9182.3);
      final life = _fract(t * speed + _fract(math.sin(fi * 51.1) * 12345.6));
      final y = size.height * (1.04 - life * 1.1);
      final sway = math.sin(t * 1.1 + fi * 1.9 + life * 4.0) * (14.0 + 20.0 * life);
      final x = (0.12 + sx * 0.76) * size.width + sway;
      final alpha = math.sin(life * math.pi) * 0.82;
      final r = (1.0 + 1.8 * _fract(fi * 0.29)) * (1.0 - life * 0.45);
      canvas.drawCircle(
        Offset(x, y),
        r * 3.0,
        Paint()..color = atmosphere.glowColor.withValues(alpha: alpha * 0.24),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = atmosphere.secondaryAccent.withValues(alpha: alpha),
      );
    }
  }

  void _drawNordicCoast(Canvas canvas, Size size, double t) {
    for (int layer = 0; layer < 4; layer++) {
      final fl = layer.toDouble();
      final baseY = size.height * (0.68 + fl * 0.075);
      final amp = (10.0 + fl * 6.0) * (1.0 + audioLevel * 0.35);
      final freq = 0.008 - fl * 0.0009;
      final speed = 0.38 + fl * 0.14;

      final path = Path()..moveTo(0, size.height);
      final crest = Path();
      const steps = 40;
      for (int s = 0; s <= steps; s++) {
        final x = size.width * s / steps;
        final wave = math.sin(x * freq + t * speed + fl * 1.7) * amp +
            math.cos(x * freq * 1.7 - t * speed * 0.65 + fl) * (amp * 0.4);
        final pt = Offset(x, baseY + wave);
        path.lineTo(pt.dx, pt.dy);
        if (s == 0) {
          crest.moveTo(pt.dx, pt.dy);
        } else {
          crest.lineTo(pt.dx, pt.dy);
        }
      }
      path
        ..lineTo(size.width, size.height)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              atmosphere.accent.withValues(alpha: 0.11 + fl * 0.03),
              atmosphere.baseBottom.withValues(alpha: 0.36 + fl * 0.08),
            ],
          ).createShader(Rect.fromLTWH(0, baseY - amp, size.width, size.height - baseY + amp)),
      );
      canvas.drawPath(
        crest,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.10 + fl * 0.025),
      );
    }
  }

  void _drawOrbitalDrift(Canvas canvas, Size size, double t) {
    final starP = Paint();
    for (int i = 0; i < 72; i++) {
      final fi = i.toDouble();
      final x = _fract(math.sin(fi * 127.1) * 43758.5) * size.width;
      final y = _fract(math.sin(fi * 311.7) * 29831.2) * size.height;
      final tw = 0.2 + 0.8 * (0.5 + 0.5 * math.sin(t * (0.7 + _fract(fi * 0.37) * 1.5) + fi));
      final r = 0.6 + 1.25 * _fract(math.sin(fi * 71.3) * 9912.3);
      starP.color = Colors.white.withValues(alpha: tw * 0.62);
      canvas.drawCircle(Offset(x, y), r, starP);
    }

    for (int band = 0; band < 2; band++) {
      final fb = band.toDouble();
      final midY = size.height * (0.24 + fb * 0.14);
      final path = Path();
      const steps = 36;
      for (int s = 0; s <= steps; s++) {
        final u = s / steps;
        final x = u * size.width;
        final y = midY +
            math.sin(u * (4.6 + fb) + t * (0.28 - fb * 0.08) + fb) * (size.height * 0.07) +
            math.cos(u * 8.0 - t * 0.18 + fb * 2.0) * (size.height * 0.03);
        if (s == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = band == 0 ? 38 : 24
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16)
          ..shader = LinearGradient(
            colors: [
              Colors.transparent,
              (band == 0 ? atmosphere.secondaryAccent : atmosphere.accent)
                  .withValues(alpha: (0.22 + audioLevel * 0.14).clamp(0.0, 0.55)),
              (band == 0 ? atmosphere.accent : atmosphere.secondaryAccent)
                  .withValues(alpha: (0.28 + audioLevel * 0.14).clamp(0.0, 0.55)),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, midY - 60, size.width, 120)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) {
    return oldDelegate.atmosphere.id != atmosphere.id ||
        (oldDelegate.audioLevel - audioLevel).abs() > 0.008;
  }
}
