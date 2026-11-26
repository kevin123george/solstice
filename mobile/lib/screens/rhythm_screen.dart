import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../models/atmosphere.dart';
import '../state/solstice_controller.dart';
import '../widgets/glass_surface.dart';

class RhythmScreen extends StatefulWidget {
  final SolsticeController controller;

  const RhythmScreen({super.key, required this.controller});

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen> {
  bool _showParkedTab = false;

  String _formatDateTime(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$m/$d · $h:$min';
  }

  Color _heatmapColor(int level, Color accent) => switch (level) {
        0 => Colors.white.withValues(alpha: 0.055),
        1 => accent.withValues(alpha: 0.28),
        2 => accent.withValues(alpha: 0.52),
        3 => accent.withValues(alpha: 0.78),
        _ => accent,
      };

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final atm = c.atmosphere;
    final stats = c.lastSevenDaysStats;
    final maxMins = math.max(30, stats.fold(0, (m, d) => math.max(m, d.minutes)));
    final heatmap = c.consistencyHeatmap;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Today',
                  value: '${c.todayFocusedMinutes}',
                  unit: 'min',
                  icon: CupertinoIcons.sun_max_fill,
                  accent: atm.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Streak',
                  value: '${c.currentStreakDays}',
                  unit: c.currentStreakDays == 1 ? 'day' : 'days',
                  icon: CupertinoIcons.flame_fill,
                  accent: atm.secondaryAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Parked',
                  value: '${c.unresolvedThoughts.length}',
                  unit: 'open',
                  icon: CupertinoIcons.tray_arrow_down_fill,
                  accent: atm.accent,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          GlassSurface(
            borderRadius: BorderRadius.circular(24),
            tintColor: atm.accent,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Seven-Day Rhythm', style: solsticeSerifStyle(fontSize: 17)),
                    const Spacer(),
                    if (c.hasOnlySampleSessions)
                      Text(
                        'Sample',
                        style: solsticeSerifStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: Colors.white.withValues(alpha: 0.42),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 126,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: stats.map((day) {
                      final barH = day.minutes > 0 ? math.max(12.0, (day.minutes / maxMins) * 84.0) : 5.0;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              day.minutes > 0 ? '${day.minutes}m' : '',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: day.isToday ? 0.92 : 0.44),
                                fontSize: 10,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                Container(
                                  width: 14,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.055),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                Container(
                                  width: 14,
                                  height: barH,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: day.isToday
                                        ? [BoxShadow(color: atm.accent.withValues(alpha: 0.5), blurRadius: 8)]
                                        : null,
                                    gradient: day.isToday
                                        ? LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Colors.white.withValues(alpha: 0.95), atm.accent, atm.secondaryAccent],
                                          )
                                        : LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.white.withValues(alpha: 0.42),
                                              Colors.white.withValues(alpha: 0.14),
                                            ],
                                          ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Text(
                              day.label,
                              style: TextStyle(
                                color: day.isToday ? Colors.white : Colors.white.withValues(alpha: 0.48),
                                fontSize: 11,
                                fontWeight: day.isToday ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          GlassSurface(
            borderRadius: BorderRadius.circular(24),
            tintColor: atm.accent,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('12-Week Consistency', style: solsticeSerifStyle(fontSize: 16.5)),
                    const Spacer(),
                    for (int lvl = 0; lvl < 5; lvl++)
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: _heatmapColor(lvl, atm.accent),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 13),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 14,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemCount: heatmap.length,
                  itemBuilder: (_, idx) {
                    final cell = heatmap[idx];
                    return Container(
                      decoration: BoxDecoration(
                        color: _heatmapColor(cell.level, atm.accent),
                        borderRadius: BorderRadius.circular(4),
                        border: cell.isToday ? Border.all(color: Colors.white.withValues(alpha: 0.85), width: 0.9) : null,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          GlassSurface(
            borderRadius: BorderRadius.circular(24),
            tintColor: atm.secondaryAccent,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SegTextTab(
                      label: 'Intentions',
                      active: !_showParkedTab,
                      accent: atm.accent,
                      onTap: () => setState(() => _showParkedTab = false),
                    ),
                    const SizedBox(width: 16),
                    _SegTextTab(
                      label: c.unresolvedThoughts.isEmpty
                          ? 'Parked'
                          : 'Parked (${c.unresolvedThoughts.length})',
                      active: _showParkedTab,
                      accent: atm.accent,
                      onTap: () => setState(() => _showParkedTab = true),
                    ),
                    const Spacer(),
                    if (!_showParkedTab && c.sessions.isNotEmpty)
                      GestureDetector(
                        onTap: c.clearHistory,
                        child: Text('Clear', style: TextStyle(color: Colors.white.withValues(alpha: 0.42), fontSize: 12)),
                      )
                    else if (_showParkedTab)
                      GestureDetector(
                        onTap: () => showParkThoughtSheet(context, c),
                        child: Text('+ Add', style: TextStyle(color: atm.accent, fontSize: 12, fontWeight: FontWeight.w500)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (!_showParkedTab)
                  c.sessions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'Completed focus blocks will appear here.',
                              style: solsticeSerifStyle(
                                fontSize: 13.5,
                                fontStyle: FontStyle.italic,
                                color: Colors.white.withValues(alpha: 0.46),
                              ),
                            ),
                          ),
                        )
                      : Column(
                          children: c.sessions.take(20).map((s) {
                            final sAtm = Atmosphere.forId(s.atmosphereId);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.045),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: sAtm.accent.withValues(alpha: 0.14),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(sAtm.icon, size: 14, color: sAtm.accent),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.intention,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500),
                                        ),
                                        Text(
                                          '${sAtm.name} · ${_formatDateTime(s.completedAt)}',
                                          style: TextStyle(color: Colors.white.withValues(alpha: 0.44), fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${s.durationMinutes}m',
                                    style: TextStyle(
                                      color: sAtm.accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        )
                else
                  c.parkedThoughts.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'Park intrusive thoughts during Focus to review them here.',
                              textAlign: TextAlign.center,
                              style: solsticeSerifStyle(
                                fontSize: 13.5,
                                fontStyle: FontStyle.italic,
                                color: Colors.white.withValues(alpha: 0.46),
                              ),
                            ),
                          ),
                        )
                      : Column(
                          children: c.parkedThoughts.map((t) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.045),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => c.toggleThoughtResolved(t.id),
                                    child: Icon(
                                      t.isResolved ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                                      size: 18,
                                      color: t.isResolved ? atm.accent : Colors.white.withValues(alpha: 0.42),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      t.text,
                                      style: TextStyle(
                                        color: t.isResolved ? Colors.white.withValues(alpha: 0.36) : Colors.white,
                                        decoration: t.isResolved ? TextDecoration.lineThrough : null,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => c.deleteParkedThought(t.id),
                                    child: Icon(CupertinoIcons.xmark, size: 13, color: Colors.white.withValues(alpha: 0.34)),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegTextTab extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _SegTextTab({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: solsticeSerifStyle(
              fontSize: 16,
              color: active ? Colors.white : Colors.white.withValues(alpha: 0.45),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: active ? 22 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color accent;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(20),
      tintColor: accent,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent.withValues(alpha: 0.9), size: 15),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w300,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.48), fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.50), fontSize: 11),
          ),
        ],
      ),
    );
  }
}
