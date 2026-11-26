import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../models/atmosphere.dart';
import '../state/solstice_controller.dart';
import '../widgets/glass_surface.dart';

class SoundscapeScreen extends StatelessWidget {
  final SolsticeController controller;

  const SoundscapeScreen({super.key, required this.controller});

  Future<void> _promptSavePreset(BuildContext context) async {
    final textCtrl = TextEditingController();
    final atm = controller.atmosphere;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: atm.baseMid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Save Soundscape Mix', style: solsticeSerifStyle(fontSize: 19)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'e.g. Late Rain & Cedar',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: atm.accent.withValues(alpha: 0.45))),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: atm.accent)),
          ),
          onSubmitted: (_) {
            controller.saveMixPreset(textCtrl.text);
            Navigator.of(ctx).pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: Colors.white.withValues(alpha: 0.58))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: atm.accent, foregroundColor: Colors.black),
            onPressed: () {
              controller.saveMixPreset(textCtrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final atm = c.atmosphere;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassSurface(
            borderRadius: BorderRadius.circular(26),
            tintColor: atm.accent,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Procedural Soundscape',
                            style: solsticeSerifStyle(fontSize: 20),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Stereo hall reverb · Evolving harmony · Felt piano',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.48), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: c.resetMixToAtmosphere,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Text(
                          'Reset',
                          style: TextStyle(
                            color: atm.accent.withValues(alpha: 0.9),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    GestureDetector(
                      onTap: c.toggleSound,
                      child: Icon(
                        c.isSoundPlaying ? CupertinoIcons.speaker_2_fill : CupertinoIcons.speaker_slash_fill,
                        color: c.isSoundPlaying ? atm.accent : Colors.white.withValues(alpha: 0.40),
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: atm.accent,
                          inactiveTrackColor: Colors.white.withValues(alpha: 0.10),
                          thumbColor: Colors.white,
                          overlayColor: atm.accent.withValues(alpha: 0.16),
                          trackHeight: 2.8,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                        ),
                        child: Slider(
                          value: c.masterVolume,
                          onChanged: c.setMasterVolume,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${(c.masterVolume * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          GlassSurface(
            borderRadius: BorderRadius.circular(28),
            tintColor: atm.accent,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
            child: SizedBox(
              height: 282,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: SoundChannel.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final ch = SoundChannel.values[idx];
                  final val = c.mix.valueFor(ch);
                  final meter = idx < c.channelLevels.length ? c.channelLevels[idx] : 0.0;
                  return _CrystalTubeFader(
                    channel: ch,
                    value: val,
                    meter: c.isSoundPlaying ? meter : 0.0,
                    accent: atm.accent,
                    secondaryAccent: atm.secondaryAccent,
                    onChanged: (v) => c.setChannelValue(ch, v),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 16),

          GlassSurface(
            borderRadius: BorderRadius.circular(24),
            tintColor: atm.secondaryAccent,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _promptSavePreset(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: atm.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: atm.accent.withValues(alpha: 0.36), width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.plus, color: atm.accent, size: 13),
                            const SizedBox(width: 5),
                            Text(
                              'Save Mix',
                              style: TextStyle(color: atm.accent, fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: c.previewChime,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.bell, color: atm.secondaryAccent.withValues(alpha: 0.9), size: 13),
                            const SizedBox(width: 6),
                            Text(
                              'Singing Bowl',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.80), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (c.savedMixPresets.isEmpty)
                  Text(
                    'Sculpt any blend above and save it for one-tap recall.',
                    style: solsticeSerifStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: Colors.white.withValues(alpha: 0.44),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: c.savedMixPresets.map((saved) {
                      final pAtm = Atmosphere.forId(saved.atmosphereId);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.065),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => c.applySavedMixPreset(saved),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: pAtm.accent,
                                      shape: BoxShape.circle,
                                      boxShadow: [BoxShadow(color: pAtm.accent, blurRadius: 5)],
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    saved.name,
                                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => c.deleteSavedMixPreset(saved.id),
                              child: Icon(CupertinoIcons.xmark, size: 10.5, color: Colors.white.withValues(alpha: 0.38)),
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

class _CrystalTubeFader extends StatelessWidget {
  final SoundChannel channel;
  final double value;
  final double meter;
  final Color accent;
  final Color secondaryAccent;
  final ValueChanged<double> onChanged;

  const _CrystalTubeFader({
    required this.channel,
    required this.value,
    required this.meter,
    required this.accent,
    required this.secondaryAccent,
    required this.onChanged,
  });

  static const double _trackHeight = 190;

  void _updateFromLocalY(double y) {
    final ratio = (1.0 - (y / _trackHeight)).clamp(0.0, 1.0);
    onChanged(ratio);
  }

  @override
  Widget build(BuildContext context) {
    final fillH = (_trackHeight * value).clamp(0.0, _trackHeight);
    return SizedBox(
      width: 68,
      child: Column(
        children: [
          Text(
            '${(value * 100).round()}%',
            style: TextStyle(
              color: value > 0.01 ? Colors.white.withValues(alpha: 0.90) : Colors.white.withValues(alpha: 0.34),
              fontSize: 11,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 9),
          GestureDetector(
            onTapDown: (d) => _updateFromLocalY(d.localPosition.dy),
            onVerticalDragUpdate: (d) => _updateFromLocalY(d.localPosition.dy),
            child: Container(
              width: 48,
              height: _trackHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.09),
                    Colors.black.withValues(alpha: 0.16),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned.fill(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        5,
                        (_) => Container(
                          width: 12,
                          height: 0.7,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 50),
                    width: 48,
                    height: fillH,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.92),
                          accent.withValues(alpha: 0.82),
                          secondaryAccent.withValues(alpha: 0.52),
                        ],
                        stops: const [0.0, 0.25, 1.0],
                      ),
                    ),
                  ),
                  if (meter > 0.01 && value > 0.02)
                    Container(
                      width: 48,
                      height: (fillH * (0.35 + meter).clamp(0.0, 1.0)).clamp(6.0, _trackHeight),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: Colors.white.withValues(alpha: (0.18 * (meter * 2.0).clamp(0.0, 1.0))),
                      ),
                    ),
                  Positioned(
                    left: 6,
                    top: 10,
                    bottom: 10,
                    child: Container(
                      width: 2.2,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.28),
                            Colors.white.withValues(alpha: 0.04),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 11),
          Icon(
            channel.icon,
            size: 15,
            color: value > 0.01 ? accent : Colors.white.withValues(alpha: 0.40),
          ),
          const SizedBox(height: 3),
          Text(
            channel.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: value > 0.01 ? 0.92 : 0.56),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
