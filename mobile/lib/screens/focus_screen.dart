import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../models/atmosphere.dart';
import '../models/session_models.dart';
import '../state/solstice_controller.dart';
import '../widgets/glass_surface.dart';

class FocusScreen extends StatefulWidget {
  final SolsticeController controller;

  const FocusScreen({super.key, required this.controller});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _intentionCtrl;
  late final Ticker _orbitTicker;
  final ValueNotifier<double> _orbitTime = ValueNotifier<double>(0.0);
  bool _isDraggingDial = false;
  int _lastHapticMinute = -1;

  @override
  void initState() {
    super.initState();
    _intentionCtrl = TextEditingController(text: widget.controller.intention);
    _orbitTicker = createTicker((elapsed) {
      _orbitTime.value = elapsed.inMicroseconds / 1000000.0;
    })..start();
  }

  @override
  void dispose() {
    _orbitTicker.dispose();
    _orbitTime.dispose();
    _intentionCtrl.dispose();
    super.dispose();
  }

  void _handleDialDrag(Offset localPos, double dialBoxSize) {
    final c = widget.controller;
    if (c.isTimerRunning || c.preset.isStopwatch) return;
    final center = Offset(dialBoxSize / 2, dialBoxSize / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    final mins = (angle / (2 * math.pi) * 90.0).round().clamp(5, 90);
    if (mins != _lastHapticMinute) {
      _lastHapticMinute = mins;
      c.setDurationMinutes(mins);
      if (mins % 5 == 0) {
        HapticFeedback.selectionClick();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final atm = c.atmosphere;
    final zen = c.zenModeActive;

    return LayoutBuilder(
      builder: (context, constraints) {
        final dialSize = math.min(constraints.maxWidth - 48, 286.0).clamp(220.0, 286.0);
        final dialBox = dialSize + 36;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - 12)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedOpacity(
                  opacity: zen ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 520),
                  child: IgnorePointer(
                    ignoring: zen,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: FocusPreset.values.map((p) {
                        final selected = c.preset == p;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => c.selectPreset(p),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  p.title,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.44),
                                    fontSize: 13,
                                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                  width: selected ? 18 : 0,
                                  height: 2,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(2),
                                    gradient: LinearGradient(
                                      colors: [atm.secondaryAccent, atm.accent],
                                    ),
                                    boxShadow: selected
                                        ? [BoxShadow(color: atm.accent.withValues(alpha: 0.8), blurRadius: 8)]
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () {
                    if (c.isTimerRunning) {
                      c.toggleZenMode();
                    }
                  },
                  onPanStart: (d) {
                    if (!c.isTimerRunning && !c.preset.isStopwatch) {
                      setState(() => _isDraggingDial = true);
                      _handleDialDrag(d.localPosition, dialBox);
                    }
                  },
                  onPanUpdate: (d) => _handleDialDrag(d.localPosition, dialBox),
                  onPanEnd: (_) {
                    setState(() {
                      _isDraggingDial = false;
                      _lastHapticMinute = -1;
                    });
                  },
                  child: SizedBox(
                    width: dialBox,
                    height: dialBox,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size(dialBox, dialBox),
                          painter: _CelestialHorologyPainter(
                            fraction: c.displayDialFraction,
                            atmosphere: atm,
                            audioLevel: c.isSoundPlaying ? c.liveAudioLevel : 0,
                            showHandle: !c.isTimerRunning && !c.preset.isStopwatch,
                            isDragging: _isDraggingDial,
                            isRunning: c.isTimerRunning,
                            timeListenable: _orbitTime,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              c.isTimerRunning
                                  ? 'IN FLOW'
                                  : (c.showCompletionBanner ? 'COMPLETE' : c.preset.title.toUpperCase()),
                              style: TextStyle(
                                color: atm.accent.withValues(alpha: 0.88),
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 3.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              c.displayTimeString,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.96),
                                fontSize: 58,
                                fontWeight: FontWeight.w100,
                                letterSpacing: -1.0,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                shadows: [
                                  Shadow(color: atm.glowColor.withValues(alpha: 0.38), blurRadius: 22),
                                  Shadow(color: Colors.white.withValues(alpha: 0.16), blurRadius: 6),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (c.showCompletionBanner && c.suggestedBreakReady)
                              GestureDetector(
                                onTap: c.startSuggestedBreak,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: atm.secondaryAccent.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: atm.secondaryAccent.withValues(alpha: 0.35),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Text(
                                    'Begin 5m Rest',
                                    style: solsticeSerifStyle(
                                      fontSize: 12.5,
                                      fontStyle: FontStyle.italic,
                                      color: atm.secondaryAccent,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Text(
                                _isDraggingDial
                                    ? '${c.totalSeconds ~/ 60} minutes'
                                    : (c.isTimerRunning
                                        ? (zen ? 'tap dial to reveal controls' : 'tap dial for zen stillness')
                                        : (c.preset.isStopwatch
                                            ? 'open elapsed flow'
                                            : 'drag ring to sculpt')),
                                style: solsticeSerifStyle(
                                  fontSize: 12.5,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.white.withValues(alpha: 0.44),
                                  letterSpacing: 0.3,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.white.withValues(alpha: zen ? 0.05 : 0.15),
                                width: 0.8,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.sparkles,
                                color: atm.secondaryAccent.withValues(alpha: 0.78),
                                size: 14,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _intentionCtrl,
                                  style: solsticeSerifStyle(
                                    fontSize: 15,
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Set a quiet intention…',
                                    hintStyle: solsticeSerifStyle(
                                      fontSize: 14.5,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.white.withValues(alpha: 0.36),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onChanged: c.setIntention,
                                ),
                              ),
                              if (_intentionCtrl.text.isNotEmpty && !zen)
                                GestureDetector(
                                  onTap: () {
                                    _intentionCtrl.clear();
                                    c.setIntention('');
                                  },
                                  child: Icon(
                                    CupertinoIcons.xmark,
                                    color: Colors.white.withValues(alpha: 0.35),
                                    size: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (!zen) ...[
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => showParkThoughtSheet(context, c),
                          child: GlassSurface(
                            borderRadius: BorderRadius.circular(22),
                            tintColor: c.unresolvedThoughts.isEmpty ? Colors.white : atm.accent,
                            fillColor: c.unresolvedThoughts.isEmpty
                                ? Colors.white.withValues(alpha: 0.05)
                                : atm.accent.withValues(alpha: 0.16),
                            padding: EdgeInsets.symmetric(
                              horizontal: c.unresolvedThoughts.isEmpty ? 12 : 13,
                              vertical: 11,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.tray_arrow_down,
                                  size: 15,
                                  color: c.unresolvedThoughts.isEmpty
                                      ? Colors.white.withValues(alpha: 0.68)
                                      : atm.accent,
                                ),
                                if (c.unresolvedThoughts.isNotEmpty) ...[
                                  const SizedBox(width: 5),
                                  Text(
                                    '${c.unresolvedThoughts.length}',
                                    style: TextStyle(
                                      color: atm.accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                AnimatedOpacity(
                  opacity: zen ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 520),
                  child: IgnorePointer(
                    ignoring: zen,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LuxuryGlassOrbButton(
                          icon: CupertinoIcons.arrow_counterclockwise,
                          tint: atm.accent,
                          onTap: c.resetTimer,
                        ),
                        const SizedBox(width: 20),
                        GestureDetector(
                          onTap: c.toggleTimer,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: atm.accent.withValues(alpha: c.isTimerRunning ? 0.18 : 0.34),
                                  blurRadius: 28,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: GlassSurface(
                              borderRadius: BorderRadius.circular(32),
                              tintColor: atm.accent,
                              specularStrength: 1.35,
                              fillColor: c.isTimerRunning
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : Color.lerp(Colors.white, atm.accent, 0.32)!.withValues(alpha: 0.88),
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 15),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    c.isTimerRunning ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                                    color: c.isTimerRunning
                                        ? Colors.white.withValues(alpha: 0.92)
                                        : const Color(0xFF0C121D),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    c.isTimerRunning ? 'Pause' : 'Begin Focus',
                                    style: TextStyle(
                                      color: c.isTimerRunning
                                          ? Colors.white.withValues(alpha: 0.94)
                                          : const Color(0xFF0C121D),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        _LuxuryGlassOrbButton(
                          icon: c.isTimerRunning
                              ? CupertinoIcons.checkmark
                              : CupertinoIcons.bell,
                          tint: atm.secondaryAccent,
                          onTap: () {
                            if (c.isTimerRunning || (c.preset.isStopwatch && c.elapsedOpenSeconds > 0)) {
                              c.completeSessionEarly();
                            } else {
                              c.previewChime();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LuxuryGlassOrbButton extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  const _LuxuryGlassOrbButton({
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(26),
        tintColor: tint,
        fillColor: Colors.white.withValues(alpha: 0.055),
        padding: const EdgeInsets.all(14),
        child: Icon(icon, color: Colors.white.withValues(alpha: 0.78), size: 17),
      ),
    );
  }
}

class _CelestialHorologyPainter extends CustomPainter {
  final double fraction;
  final Atmosphere atmosphere;
  final double audioLevel;
  final bool showHandle;
  final bool isDragging;
  final bool isRunning;
  final ValueNotifier<double> timeListenable;

  _CelestialHorologyPainter({
    required this.fraction,
    required this.atmosphere,
    required this.audioLevel,
    required this.showHandle,
    required this.isDragging,
    required this.isRunning,
    required this.timeListenable,
  }) : super(repaint: timeListenable);

  @override
  void paint(Canvas canvas, Size size) {
    final t = timeListenable.value;
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) / 2;
    final orbitR = outerR - 4;
    final dialR = outerR - 20;
    final ringR = dialR - 14;

    final coronaR = dialR + 12 + audioLevel * 14 + math.sin(t * 0.9) * 2.5;
    canvas.drawCircle(
      center,
      coronaR,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.68, 0.88, 1.0],
          colors: [
            Colors.transparent,
            atmosphere.accent.withValues(alpha: (0.09 + audioLevel * 0.18).clamp(0.0, 0.45)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: coronaR)),
    );

    canvas.drawCircle(
      center,
      orbitR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.55
        ..color = Colors.white.withValues(alpha: 0.09),
    );

    final satSpeed = isRunning ? 0.24 : 0.08;
    final sat1Angle = t * satSpeed - math.pi / 4;
    final sat2Angle = -t * (satSpeed * 0.65) + math.pi * 0.85;
    for (final pair in [(sat1Angle, atmosphere.accent, 2.3), (sat2Angle, atmosphere.secondaryAccent, 1.7)]) {
      final a = pair.$1;
      final col = pair.$2;
      final r = pair.$3;
      final pt = Offset(center.dx + math.cos(a) * orbitR, center.dy + math.sin(a) * orbitR);
      canvas.drawCircle(
        pt,
        r * 3.0,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
          ..color = col.withValues(alpha: 0.55),
      );
      canvas.drawCircle(pt, r, Paint()..color = Colors.white.withValues(alpha: 0.92));
    }

    final crystalR = ringR - 6;
    final crystalRect = Rect.fromCircle(center: center, radius: crystalR);
    canvas.drawCircle(
      center,
      crystalR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 1.15,
          colors: [
            atmosphere.accent.withValues(alpha: 0.11),
            Colors.black.withValues(alpha: 0.26),
            Colors.black.withValues(alpha: 0.36),
          ],
        ).createShader(crystalRect),
    );

    canvas.drawArc(
      crystalRect.deflate(2),
      -math.pi * 0.82,
      math.pi * 0.52,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.24),
            Colors.transparent,
          ],
        ).createShader(crystalRect),
    );

    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    final outerTickR = dialR + 2;
    for (int i = 0; i < 60; i++) {
      final isCardinal = i % 15 == 0;
      final isMajor = i % 5 == 0;
      final angle = (i / 60.0) * 2 * math.pi - math.pi / 2;
      final active = (i / 60.0) <= fraction;

      if (isCardinal) {
        final dotPos = Offset(
          center.dx + math.cos(angle) * (outerTickR - 4.5),
          center.dy + math.sin(angle) * (outerTickR - 4.5),
        );
        canvas.drawCircle(
          dotPos,
          2.2,
          Paint()
            ..color = active
                ? atmosphere.secondaryAccent.withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.32),
        );
      } else {
        final innerR = outerTickR - (isMajor ? 7.5 : 3.8);
        tickPaint
          ..color = active
              ? atmosphere.accent.withValues(alpha: isMajor ? 0.85 : 0.45)
              : Colors.white.withValues(alpha: isMajor ? 0.22 : 0.09)
          ..strokeWidth = isMajor ? 1.3 : 0.8;
        canvas.drawLine(
          Offset(center.dx + math.cos(angle) * innerR, center.dy + math.sin(angle) * innerR),
          Offset(center.dx + math.cos(angle) * outerTickR, center.dy + math.sin(angle) * outerTickR),
          tickPaint,
        );
      }
    }

    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white.withValues(alpha: 0.08),
    );

    final sweep = math.max(0.015, fraction * 2 * math.pi);
    final arcRect = Rect.fromCircle(center: center, radius: ringR);
    final ribbonShader = SweepGradient(
      transform: const GradientRotation(-math.pi / 2),
      stops: [0.0, (fraction * 0.55).clamp(0.05, 0.85), fraction.clamp(0.1, 1.0)],
      colors: [
        atmosphere.secondaryAccent.withValues(alpha: 0.55),
        atmosphere.accent,
        Colors.white.withValues(alpha: 0.96),
      ],
    ).createShader(arcRect);

    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
        ..color = atmosphere.accent.withValues(alpha: 0.38),
    );
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..shader = ribbonShader,
    );

    if (showHandle) {
      final angle = fraction * 2 * math.pi - math.pi / 2;
      final pos = Offset(center.dx + math.cos(angle) * ringR, center.dy + math.sin(angle) * ringR);
      final r = isDragging ? 8.5 : 6.2;

      canvas.drawCircle(
        pos,
        r + 5.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: isDragging ? 0.55 : 0.28),
      );
      canvas.drawCircle(
        pos,
        r + 3.5,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..color = atmosphere.accent.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [Colors.white, atmosphere.accent.withValues(alpha: 0.92)],
          ).createShader(Rect.fromCircle(center: pos, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialHorologyPainter old) {
    return old.fraction != fraction ||
        old.atmosphere.id != atmosphere.id ||
        old.audioLevel != audioLevel ||
        old.isDragging != isDragging ||
        old.showHandle != showHandle ||
        old.isRunning != isRunning;
  }
}
