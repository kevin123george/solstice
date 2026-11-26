import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

enum AtmosphereId {
  kyotoRain,
  alpineDawn,
  midnightCabin,
  nordicCoast,
  orbitalDrift;

  static AtmosphereId fromName(String? value) {
    return AtmosphereId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AtmosphereId.kyotoRain,
    );
  }
}

enum SoundChannel {
  rain,
  wind,
  ocean,
  fire,
  pad,
  felt,
  pulse;

  String get title => switch (this) {
        SoundChannel.rain => 'Rain',
        SoundChannel.wind => 'Wind',
        SoundChannel.ocean => 'Ocean',
        SoundChannel.fire => 'Hearth',
        SoundChannel.pad => 'Harmonic',
        SoundChannel.felt => 'Felt Notes',
        SoundChannel.pulse => 'Focus Pulse',
      };

  String get subtitle => switch (this) {
        SoundChannel.rain => 'Glass patter & drops',
        SoundChannel.wind => 'High alpine breeze',
        SoundChannel.ocean => 'Slow tidal swell',
        SoundChannel.fire => 'Warm cedar embers',
        SoundChannel.pad => 'Evolving chord',
        SoundChannel.felt => 'Sparse felt piano',
        SoundChannel.pulse => 'Subtle 40Hz clarity',
      };

  IconData get icon => switch (this) {
        SoundChannel.rain => CupertinoIcons.cloud_rain_fill,
        SoundChannel.wind => CupertinoIcons.wind,
        SoundChannel.ocean => Icons.waves_rounded,
        SoundChannel.fire => CupertinoIcons.flame_fill,
        SoundChannel.pad => CupertinoIcons.waveform,
        SoundChannel.felt => Icons.piano_rounded,
        SoundChannel.pulse => CupertinoIcons.sparkles,
      };
}

class SoundMix {
  final double rain;
  final double wind;
  final double ocean;
  final double fire;
  final double pad;
  final double felt;
  final double pulse;

  const SoundMix({
    this.rain = 0,
    this.wind = 0,
    this.ocean = 0,
    this.fire = 0,
    this.pad = 0,
    this.felt = 0,
    this.pulse = 0,
  });

  static const silent = SoundMix();

  double valueFor(SoundChannel channel) => switch (channel) {
        SoundChannel.rain => rain,
        SoundChannel.wind => wind,
        SoundChannel.ocean => ocean,
        SoundChannel.fire => fire,
        SoundChannel.pad => pad,
        SoundChannel.felt => felt,
        SoundChannel.pulse => pulse,
      };

  SoundMix withChannel(SoundChannel channel, double rawValue) {
    final v = rawValue.clamp(0.0, 1.0);
    return SoundMix(
      rain: channel == SoundChannel.rain ? v : rain,
      wind: channel == SoundChannel.wind ? v : wind,
      ocean: channel == SoundChannel.ocean ? v : ocean,
      fire: channel == SoundChannel.fire ? v : fire,
      pad: channel == SoundChannel.pad ? v : pad,
      felt: channel == SoundChannel.felt ? v : felt,
      pulse: channel == SoundChannel.pulse ? v : pulse,
    );
  }

  Map<String, dynamic> toJson() => {
        'rain': rain,
        'wind': wind,
        'ocean': ocean,
        'fire': fire,
        'pad': pad,
        'felt': felt,
        'pulse': pulse,
      };

  factory SoundMix.fromJson(Map<String, dynamic>? json) {
    if (json == null) return SoundMix.silent;
    double d(String k) => ((json[k] as num?) ?? 0.0).toDouble().clamp(0.0, 1.0);
    return SoundMix(
      rain: d('rain'),
      wind: d('wind'),
      ocean: d('ocean'),
      fire: d('fire'),
      pad: d('pad'),
      felt: d('felt'),
      pulse: d('pulse'),
    );
  }
}

class Atmosphere {
  final AtmosphereId id;
  final String name;
  final String shortName;
  final String tagline;
  final IconData icon;
  final Color baseTop;
  final Color baseMid;
  final Color baseBottom;
  final Color accent;
  final Color secondaryAccent;
  final Color glowColor;
  final List<List<double>> chordProgression;
  final List<double> feltScale;
  final SoundMix defaultMix;

  const Atmosphere({
    required this.id,
    required this.name,
    required this.shortName,
    required this.tagline,
    required this.icon,
    required this.baseTop,
    required this.baseMid,
    required this.baseBottom,
    required this.accent,
    required this.secondaryAccent,
    required this.glowColor,
    required this.chordProgression,
    required this.feltScale,
    required this.defaultMix,
  });

  static const List<Atmosphere> all = [
    Atmosphere(
      id: AtmosphereId.kyotoRain,
      name: 'Kyoto Rain',
      shortName: 'Kyoto',
      tagline: 'Slate glass, warm lantern mist',
      icon: CupertinoIcons.cloud_rain_fill,
      baseTop: Color(0xFF0F1724),
      baseMid: Color(0xFF1A2638),
      baseBottom: Color(0xFF0D121C),
      accent: Color(0xFF8FCCF5),
      secondaryAccent: Color(0xFFF5BD70),
      glowColor: Color(0xFF6BADEB),
      chordProgression: [
        [146.83, 220.00, 329.63, 349.23],
        [116.54, 220.00, 293.66, 349.23],
        [196.00, 233.08, 293.66, 349.23],
        [110.00, 220.00, 293.66, 329.63],
      ],
      feltScale: [293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 659.25, 880.00],
      defaultMix: SoundMix(rain: 0.68, wind: 0.20, pad: 0.34, felt: 0.38),
    ),
    Atmosphere(
      id: AtmosphereId.alpineDawn,
      name: 'Alpine Dawn',
      shortName: 'Alpine',
      tagline: 'Rose gold over glacier air',
      icon: CupertinoIcons.sunrise_fill,
      baseTop: Color(0xFF211C33),
      baseMid: Color(0xFF3D293D),
      baseBottom: Color(0xFF1A1726),
      accent: Color(0xFFFABF94),
      secondaryAccent: Color(0xFFC2ADFA),
      glowColor: Color(0xFFF7997A),
      chordProgression: [
        [174.61, 261.63, 392.00, 440.00],
        [146.83, 261.63, 349.23, 440.00],
        [116.54, 261.63, 293.66, 349.23],
        [130.81, 220.00, 293.66, 392.00],
      ],
      feltScale: [349.23, 392.00, 440.00, 523.25, 587.33, 698.46, 783.99, 880.00],
      defaultMix: SoundMix(wind: 0.48, pad: 0.46, felt: 0.44, pulse: 0.12),
    ),
    Atmosphere(
      id: AtmosphereId.midnightCabin,
      name: 'Midnight Cabin',
      shortName: 'Cabin',
      tagline: 'Smoked cedar & hearth embers',
      icon: CupertinoIcons.flame_fill,
      baseTop: Color(0xFF1C120F),
      baseMid: Color(0xFF301C14),
      baseBottom: Color(0xFF120D0A),
      accent: Color(0xFFFCA357),
      secondaryAccent: Color(0xFFF5D694),
      glowColor: Color(0xFFF2732E),
      chordProgression: [
        [130.81, 196.00, 293.66, 329.63],
        [110.00, 196.00, 246.94, 329.63],
        [174.61, 220.00, 261.63, 329.63],
        [196.00, 246.94, 293.66, 329.63],
      ],
      feltScale: [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25],
      defaultMix: SoundMix(rain: 0.22, wind: 0.10, fire: 0.74, pad: 0.26, felt: 0.30),
    ),
    Atmosphere(
      id: AtmosphereId.nordicCoast,
      name: 'Nordic Coast',
      shortName: 'Nordic',
      tagline: 'Deep fjord swell & sea mist',
      icon: Icons.waves_rounded,
      baseTop: Color(0xFF0A1C24),
      baseMid: Color(0xFF123038),
      baseBottom: Color(0xFF08141C),
      accent: Color(0xFF73E0D1),
      secondaryAccent: Color(0xFF9ED6F5),
      glowColor: Color(0xFF47BDB8),
      chordProgression: [
        [164.81, 246.94, 369.99, 440.00],
        [130.81, 246.94, 293.66, 392.00],
        [196.00, 246.94, 369.99, 440.00],
        [146.83, 220.00, 329.63, 369.99],
      ],
      feltScale: [329.63, 369.99, 392.00, 493.88, 587.33, 659.25, 739.99, 987.77],
      defaultMix: SoundMix(wind: 0.28, ocean: 0.76, pad: 0.32, felt: 0.26),
    ),
    Atmosphere(
      id: AtmosphereId.orbitalDrift,
      name: 'Orbital Drift',
      shortName: 'Orbital',
      tagline: 'Starlight & aurora stillness',
      icon: CupertinoIcons.sparkles,
      baseTop: Color(0xFF0D0D1F),
      baseMid: Color(0xFF1A1438),
      baseBottom: Color(0xFF0A0A17),
      accent: Color(0xFFAD99FF),
      secondaryAccent: Color(0xFF5CEBDB),
      glowColor: Color(0xFF8F70FA),
      chordProgression: [
        [110.00, 164.81, 246.94, 277.18],
        [185.00, 220.00, 246.94, 329.63],
        [146.83, 220.00, 277.18, 329.63],
        [164.81, 220.00, 246.94, 329.63],
      ],
      feltScale: [277.18, 329.63, 369.99, 440.00, 493.88, 554.37, 659.25, 880.00],
      defaultMix: SoundMix(wind: 0.16, pad: 0.62, felt: 0.48, pulse: 0.32),
    ),
  ];

  static Atmosphere forId(AtmosphereId id) {
    return all.firstWhere((a) => a.id == id, orElse: () => all.first);
  }
}
