import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/atmosphere.dart';
import '../models/session_models.dart';
import '../state/solstice_controller.dart';
import '../widgets/glass_surface.dart';

class BreatheScreen extends StatefulWidget {
  final SolsticeController controller;

  const BreatheScreen({super.key, required this.controller});

  @override
  State<BreatheScreen> createState() => _BreatheScreenState();
}

class _BreatheScreenState extends State<BreatheScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      setState(() => _now = DateTime.now());
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  _BreathFrame _computeFrame() {
    final c = widget.controller;
    final tSec = _now.millisecondsSinceEpoch / 1000.0;
    if (!c.isBreathingActive) {
      final idle = 0.5 + 0.5 * math.sin(tSec * 0.65);
      return _BreathFrame(
        scale: 0.36 + idle * 0.16,
        rotationRad: tSec * 0.09,
        label: 'Ready to reset',
        remainingSeconds: 0,
        cycleNumber: 1,
      );
    }

    final elapsed = math.max(0.0, _now.difference(c.breathingStart).inMilliseconds / 1000.0);
    final cycleDur = c.breathingPattern.cycleDuration;
    final cycleNum = (elapsed ~/ cycleDur) + 1;
    var inCycle = elapsed % cycleDur;
    final phases = c.breathingPattern.phases;
    var prevTarget = phases.last.targetScale;

    for (final phase in phases) {
      if (inCycle <= phase.durationSeconds) {
        final u = (inCycle / phase.durationSeconds).clamp(0.0, 1.0);
        final eased = 0.5 - 0.5 * math.cos(u * math.pi);
        final scale = prevTarget + (phase.targetScale - prevTarget) * eased;
        final rem = math.max(1, (phase.durationSeconds - inCycle).ceil());
        return _BreathFrame(
          scale: scale,
          rotationRad: elapsed * 0.15,
          label: phase.label,
          remainingSeconds: rem,
          cycleNumber: cycleNum,
        );
      }
      inCycle -= phase.durationSeconds;
      prevTarget = phase.targetScale;
    }

    return _BreathFrame(
      scale: 0.34,
      rotationRad: elapsed * 0.15,
      label: 'Exhale',
      remainingSeconds: 1,
      cycleNumber: cycleNum,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final atm = c.atmosphere;
    final frame = _computeFrame();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: BreathingPattern.values.map((pattern) {
              final selected = c.breathingPattern == pattern;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => c.selectBreathingPattern(pattern),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Column(
                      children: [
                        Text(
                          pattern.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.44),
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 5),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          width: selected ? 20 : 0,
                          height: 2,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            gradient: LinearGradient(colors: [atm.secondaryAccent, atm.accent]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(280, 280),
                  painter: _SacredMandalaPainter(
                    scale: frame.scale,
                    rotationRad: frame.rotationRad,
                    atmosphere: atm,
                  ),
                ),
                if (c.isBreathingActive)
                  Text(
                    '${frame.remainingSeconds}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.96),
                      fontSize: 34,
                      fontWeight: FontWeight.w100,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                else
                  Icon(CupertinoIcons.wind, color: Colors.white.withValues(alpha: 0.82), size: 26),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Text(
            frame.label,
            style: solsticeSerifStyle(
              fontSize: 25,
              fontStyle: FontStyle.italic,
              color: Colors.white.withValues(alpha: 0.96),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            c.isBreathingActive
                ? 'Cycle ${frame.cycleNumber} · Harmonic sound swells with your breath'
                : c.breathingPattern.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 12.5,
              letterSpacing: 0.2,
            ),
          ),

          const SizedBox(height: 28),

          GestureDetector(
            onTap: c.toggleBreathing,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: atm.accent.withValues(alpha: c.isBreathingActive ? 0.14 : 0.30),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(30),
                tintColor: atm.accent,
                specularStrength: 1.3,
                fillColor: c.isBreathingActive
                    ? Colors.white.withValues(alpha: 0.10)
                    : Color.lerp(Colors.white, atm.accent, 0.30)!.withValues(alpha: 0.88),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      c.isBreathingActive ? CupertinoIcons.stop_fill : CupertinoIcons.play_fill,
                      size: 15,
                      color: c.isBreathingActive ? Colors.white : const Color(0xFF0C121D),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      c.isBreathingActive ? 'End Breathing' : 'Begin Guided Breath',
                      style: TextStyle(
                        color: c.isBreathingActive ? Colors.white : const Color(0xFF0C121D),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreathFrame {
  final double scale;
  final double rotationRad;
  final String label;
  final int remainingSeconds;
  final int cycleNumber;

  const _BreathFrame({
    required this.scale,
    required this.rotationRad,
    required this.label,
    required this.remainingSeconds,
    required this.cycleNumber,
  });
}

class _SacredMandalaPainter extends CustomPainter {
  final double scale;
  final double rotationRad;
  final Atmosphere atmosphere;

  _SacredMandalaPainter({
    required this.scale,
    required this.rotationRad,
    required this.atmosphere,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final auraR = 82 + scale * 52;
    canvas.drawCircle(
      center,
      auraR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            atmosphere.accent.withValues(alpha: 0.34),
            atmosphere.secondaryAccent.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: auraR)),
    );

    canvas.drawCircle(
      center,
      74 + scale * 46,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = atmosphere.secondaryAccent.withValues(alpha: 0.24),
    );

    final outerPetalR = 36 + scale * 22;
    final outerOffset = 12 + scale * 40;
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + rotationRad;
      final pCenter = Offset(
        center.dx + math.cos(angle) * outerOffset,
        center.dy + math.sin(angle) * outerOffset,
      );
      final pRect = Rect.fromCircle(center: pCenter, radius: outerPetalR);
      canvas.drawCircle(
        pCenter,
        outerPetalR,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              atmosphere.accent.withValues(alpha: 0.26),
              atmosphere.secondaryAccent.withValues(alpha: 0.10),
            ],
          ).createShader(pRect),
      );
      canvas.drawCircle(
        pCenter,
        outerPetalR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = Colors.white.withValues(alpha: 0.22),
      );
    }

    final innerPetalR = 26 + scale * 14;
    final innerOffset = 8 + scale * 22;
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - rotationRad * 0.7 + math.pi / 6;
      final pCenter = Offset(
        center.dx + math.cos(angle) * innerOffset,
        center.dy + math.sin(angle) * innerOffset,
      );
      canvas.drawCircle(
        pCenter,
        innerPetalR,
        Paint()..color = atmosphere.secondaryAccent.withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        pCenter,
        innerPetalR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65
          ..color = Colors.white.withValues(alpha: 0.18),
      );
    }

    final coreR = 34 + scale * 10;
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Colors.white.withValues(alpha: 0.24 + scale * 0.16),
            atmosphere.accent.withValues(alpha: 0.12),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: coreR)),
    );
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.40),
    );
  }

  @override
  bool shouldRepaint(covariant _SacredMandalaPainter old) {
    return old.scale != scale ||
        old.rotationRad != rotationRad ||
        old.atmosphere.id != atmosphere.id;
  }
}
