import 'package:flutter/cupertino.dart';
import 'atmosphere.dart';

enum StudioTab {
  focus,
  sound,
  breathe,
  rhythm;

  String get title => switch (this) {
        StudioTab.focus => 'Focus',
        StudioTab.sound => 'Sound',
        StudioTab.breathe => 'Breathe',
        StudioTab.rhythm => 'Rhythm',
      };

  IconData get icon => switch (this) {
        StudioTab.focus => CupertinoIcons.timer,
        StudioTab.sound => CupertinoIcons.slider_horizontal_3,
        StudioTab.breathe => CupertinoIcons.wind,
        StudioTab.rhythm => CupertinoIcons.chart_bar_fill,
      };
}

enum FocusPreset {
  pomodoro,
  deepWork,
  shortBreak,
  openFlow;

  String get title => switch (this) {
        FocusPreset.pomodoro => 'Focus',
        FocusPreset.deepWork => 'Deep Work',
        FocusPreset.shortBreak => 'Rest',
        FocusPreset.openFlow => 'Open Flow',
      };

  int get defaultMinutes => switch (this) {
        FocusPreset.pomodoro => 25,
        FocusPreset.deepWork => 50,
        FocusPreset.shortBreak => 5,
        FocusPreset.openFlow => 0,
      };

  bool get isStopwatch => this == FocusPreset.openFlow;
}

class BreathPhase {
  final String label;
  final double durationSeconds;
  final double targetScale;

  const BreathPhase(this.label, this.durationSeconds, this.targetScale);
}

enum BreathingPattern {
  calm478,
  box4444,
  resonant55;

  String get title => switch (this) {
        BreathingPattern.calm478 => 'Calm 4·7·8',
        BreathingPattern.box4444 => 'Box 4·4·4·4',
        BreathingPattern.resonant55 => 'Resonant 5·5',
      };

  String get subtitle => switch (this) {
        BreathingPattern.calm478 => 'Unwind nervous system',
        BreathingPattern.box4444 => 'Steady tactical clarity',
        BreathingPattern.resonant55 => 'Balanced heart coherence',
      };

  List<BreathPhase> get phases => switch (this) {
        BreathingPattern.calm478 => const [
            BreathPhase('Inhale softly', 4.0, 1.0),
            BreathPhase('Hold gently', 7.0, 1.0),
            BreathPhase('Exhale completely', 8.0, 0.34),
          ],
        BreathingPattern.box4444 => const [
            BreathPhase('Inhale', 4.0, 1.0),
            BreathPhase('Hold', 4.0, 1.0),
            BreathPhase('Exhale', 4.0, 0.34),
            BreathPhase('Rest empty', 4.0, 0.34),
          ],
        BreathingPattern.resonant55 => const [
            BreathPhase('Breathe in', 5.5, 1.0),
            BreathPhase('Breathe out', 5.5, 0.34),
          ],
      };

  double get cycleDuration => phases.fold(0.0, (a, b) => a + b.durationSeconds);
}

class FocusSessionRecord {
  final String id;
  final String intention;
  final int durationSeconds;
  final AtmosphereId atmosphereId;
  final String presetTitle;
  final DateTime completedAt;
  final bool isSample;

  const FocusSessionRecord({
    required this.id,
    required this.intention,
    required this.durationSeconds,
    required this.atmosphereId,
    required this.presetTitle,
    required this.completedAt,
    this.isSample = false,
  });

  int get durationMinutes => (durationSeconds / 60.0).round().clamp(1, 999);

  Map<String, dynamic> toJson() => {
        'id': id,
        'intention': intention,
        'durationSeconds': durationSeconds,
        'atmosphereId': atmosphereId.name,
        'presetTitle': presetTitle,
        'completedAt': completedAt.toIso8601String(),
        'isSample': isSample,
      };

  factory FocusSessionRecord.fromJson(Map<String, dynamic> json) {
    return FocusSessionRecord(
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      intention: (json['intention'] as String?) ?? 'Focus Session',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 1500,
      atmosphereId: AtmosphereId.fromName(json['atmosphereId'] as String?),
      presetTitle: (json['presetTitle'] as String?) ?? 'Focus',
      completedAt: DateTime.tryParse((json['completedAt'] as String?) ?? '') ?? DateTime.now(),
      isSample: (json['isSample'] as bool?) ?? false,
    );
  }
}

enum ThoughtTag {
  note,
  idea,
  task,
  later;

  String get title => switch (this) {
        ThoughtTag.note => 'Note',
        ThoughtTag.idea => 'Idea',
        ThoughtTag.task => 'Task',
        ThoughtTag.later => 'Later',
      };

  static ThoughtTag fromName(String? raw) {
    return ThoughtTag.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ThoughtTag.note,
    );
  }
}

class ParkedThought {
  final String id;
  final String text;
  final bool isResolved;
  final ThoughtTag tag;
  final DateTime createdAt;

  const ParkedThought({
    required this.id,
    required this.text,
    this.isResolved = false,
    this.tag = ThoughtTag.note,
    required this.createdAt,
  });

  ParkedThought copyWith({bool? isResolved, ThoughtTag? tag}) => ParkedThought(
        id: id,
        text: text,
        isResolved: isResolved ?? this.isResolved,
        tag: tag ?? this.tag,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'isResolved': isResolved,
        'tag': tag.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ParkedThought.fromJson(Map<String, dynamic> json) => ParkedThought(
        id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
        text: (json['text'] as String?) ?? '',
        isResolved: (json['isResolved'] as bool?) ?? false,
        tag: ThoughtTag.fromName(json['tag'] as String?),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      );
}

class SavedMixPreset {
  final String id;
  final String name;
  final AtmosphereId atmosphereId;
  final SoundMix mix;

  const SavedMixPreset({
    required this.id,
    required this.name,
    required this.atmosphereId,
    required this.mix,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'atmosphereId': atmosphereId.name,
        'mix': mix.toJson(),
      };

  factory SavedMixPreset.fromJson(Map<String, dynamic> json) => SavedMixPreset(
        id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: (json['name'] as String?) ?? 'Custom Mix',
        atmosphereId: AtmosphereId.fromName(json['atmosphereId'] as String?),
        mix: SoundMix.fromJson(json['mix'] as Map<String, dynamic>?),
      );
}

class DayStat {
  final DateTime date;
  final String label;
  final int minutes;
  final bool isToday;

  const DayStat({
    required this.date,
    required this.label,
    required this.minutes,
    required this.isToday,
  });
}

class HeatmapCell {
  final DateTime date;
  final int minutes;
  final int level;
  final bool isToday;

  const HeatmapCell({
    required this.date,
    required this.minutes,
    required this.level,
    required this.isToday,
  });
}
