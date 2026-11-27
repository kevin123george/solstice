import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/atmosphere.dart';
import '../models/session_models.dart';
import '../services/native_bridge.dart';
import '../services/weather_service.dart';

class SolsticeController extends ChangeNotifier {
  final SolsticeNativeBridge _bridge = SolsticeNativeBridge();

  // Navigation & Zen Mode
  StudioTab _selectedTab = StudioTab.focus;
  bool _zenModeActive = false;

  // Atmosphere & Sound
  AtmosphereId _atmosphereId = AtmosphereId.kyotoRain;
  SoundMix _mix = Atmosphere.forId(AtmosphereId.kyotoRain).defaultMix;
  double _masterVolume = 0.72;
  bool _isSoundPlaying = true;
  double _liveAudioLevel = 0.0;
  List<double> _channelLevels = List<double>.filled(7, 0.0);
  List<SavedMixPreset> _savedMixPresets = [];

  // Timer
  FocusPreset _preset = FocusPreset.pomodoro;
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  int _elapsedOpenSeconds = 0;
  bool _isTimerRunning = false;
  bool _pauseSoundWithTimer = true;
  bool _soundPausedByTimer = false;
  String _intention = '';
  bool _showCompletionBanner = false;
  bool _suggestedBreakReady = false;

  // Breathing
  BreathingPattern _breathingPattern = BreathingPattern.calm478;
  bool _isBreathingActive = false;
  DateTime _breathingStart = DateTime.now();

  // Ambient Clock & Opt-In Live Weather
  bool _showAmbientClock = true;
  bool _weatherEnabled = false;
  String _weatherCityOverride = '';
  bool _weatherUseFahrenheit = false;
  bool _syncAtmosphereToWeather = false;
  WeatherSnapshot? _weatherSnapshot;
  bool _isLoadingWeather = false;
  String? _weatherError;
  DateTime _now = DateTime.now();

  // Data
  List<FocusSessionRecord> _sessions = [];
  List<ParkedThought> _parkedThoughts = [];

  Timer? _countdownTimer;
  Timer? _meterTimer;
  Timer? _clockTimer;
  Timer? _weatherTimer;
  String? _storageDir;
  double _lastBreathAudioSent = -1.0;

  // Getters
  StudioTab get selectedTab => _selectedTab;
  bool get zenModeActive => _zenModeActive;
  AtmosphereId get atmosphereId => _atmosphereId;
  Atmosphere get atmosphere => Atmosphere.forId(_atmosphereId);
  SoundMix get mix => _mix;
  double get masterVolume => _masterVolume;
  bool get isSoundPlaying => _isSoundPlaying;
  double get liveAudioLevel => _liveAudioLevel;
  List<double> get channelLevels => _channelLevels;
  List<SavedMixPreset> get savedMixPresets => List.unmodifiable(_savedMixPresets);

  FocusPreset get preset => _preset;
  int get totalSeconds => _totalSeconds;
  int get remainingSeconds => _remainingSeconds;
  int get elapsedOpenSeconds => _elapsedOpenSeconds;
  bool get isTimerRunning => _isTimerRunning;
  bool get pauseSoundWithTimer => _pauseSoundWithTimer;
  String get intention => _intention;
  bool get showCompletionBanner => _showCompletionBanner;
  bool get suggestedBreakReady => _suggestedBreakReady;

  BreathingPattern get breathingPattern => _breathingPattern;
  bool get isBreathingActive => _isBreathingActive;
  DateTime get breathingStart => _breathingStart;

  bool get showAmbientClock => _showAmbientClock;
  bool get weatherEnabled => _weatherEnabled;
  String get weatherCityOverride => _weatherCityOverride;
  bool get weatherUseFahrenheit => _weatherUseFahrenheit;
  bool get syncAtmosphereToWeather => _syncAtmosphereToWeather;
  WeatherSnapshot? get weatherSnapshot => _weatherSnapshot;
  bool get isLoadingWeather => _isLoadingWeather;
  String? get weatherError => _weatherError;
  String get currentTimeString =>
      '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';

  List<FocusSessionRecord> get sessions => List.unmodifiable(_sessions);
  List<ParkedThought> get parkedThoughts => List.unmodifiable(_parkedThoughts);
  List<ParkedThought> get unresolvedThoughts =>
      _parkedThoughts.where((t) => !t.isResolved).toList();
  bool get hasOnlySampleSessions =>
      _sessions.isNotEmpty && _sessions.every((s) => s.isSample);

  double get progress {
    if (_preset.isStopwatch) {
      return (_elapsedOpenSeconds % 3600) / 3600.0;
    }
    if (_totalSeconds <= 0) return 0.0;
    return (1.0 - (_remainingSeconds / _totalSeconds)).clamp(0.0, 1.0);
  }

  double get displayDialFraction {
    if (_isTimerRunning || (!_preset.isStopwatch && _remainingSeconds != _totalSeconds)) {
      return progress;
    }
    if (_preset.isStopwatch) return progress;
    return (_totalSeconds / (90.0 * 60.0)).clamp(0.05, 1.0);
  }

  String get displayTimeString {
    final secs = _preset.isStopwatch ? _elapsedOpenSeconds : _remainingSeconds;
    final mins = secs ~/ 60;
    final rem = secs % 60;
    return '${mins.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
  }

  int get todayFocusedMinutes {
    final now = DateTime.now();
    return _sessions
        .where((s) => _isSameDay(s.completedAt, now))
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  int get currentStreakDays {
    if (_sessions.isEmpty) return 0;
    final days = _sessions.map((s) => _dayOnly(s.completedAt)).toSet();
    var check = _dayOnly(DateTime.now());
    if (!days.contains(check)) {
      final yesterday = check.subtract(const Duration(days: 1));
      if (days.contains(yesterday)) {
        check = yesterday;
      } else {
        return 0;
      }
    }
    var streak = 0;
    while (days.contains(check)) {
      streak++;
      check = check.subtract(const Duration(days: 1));
    }
    return streak;
  }

  List<DayStat> get lastSevenDaysStats {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = _dayOnly(DateTime.now());
    return List.generate(7, (idx) {
      final offset = 6 - idx;
      final day = today.subtract(Duration(days: offset));
      final mins = _sessions
          .where((s) => _isSameDay(s.completedAt, day))
          .fold(0, (sum, s) => sum + s.durationMinutes);
      return DayStat(
        date: day,
        label: weekdays[day.weekday - 1],
        minutes: mins,
        isToday: offset == 0,
      );
    });
  }

  List<HeatmapCell> get consistencyHeatmap {
    final today = _dayOnly(DateTime.now());
    final map = <DateTime, int>{};
    for (final s in _sessions) {
      final d = _dayOnly(s.completedAt);
      map[d] = (map[d] ?? 0) + s.durationMinutes;
    }
    return List.generate(84, (idx) {
      final offset = 83 - idx;
      final day = today.subtract(Duration(days: offset));
      final mins = map[day] ?? 0;
      final level = mins == 0
          ? 0
          : mins < 25
              ? 1
              : mins < 60
                  ? 2
                  : mins < 110
                      ? 3
                      : 4;
      return HeatmapCell(date: day, minutes: mins, level: level, isToday: offset == 0);
    });
  }

  SolsticeController() {
    _sessions = _seedSampleSessions();
    _initAsync();
  }

  Future<void> _initAsync() async {
    _storageDir = await _bridge.getStoragePath();
    await _loadFromDisk();
    _syncAudio();
    _startMeterLoop();
    _startClockLoop();
    if (_weatherEnabled) {
      _startWeatherLoop();
    }
    notifyListeners();
  }

  void _startClockLoop() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final next = DateTime.now();
      if (next.minute != _now.minute || next.hour != _now.hour) {
        _now = next;
        notifyListeners();
      }
    });
  }

  void setShowAmbientClock(bool value) {
    _showAmbientClock = value;
    _savePreferences();
    notifyListeners();
  }

  void setWeatherEnabled(bool value) {
    _weatherEnabled = value;
    _savePreferences();
    if (value) {
      _startWeatherLoop();
    } else {
      _weatherTimer?.cancel();
      _weatherTimer = null;
      _weatherError = null;
    }
    notifyListeners();
  }

  void setWeatherCityOverride(String city) {
    _weatherCityOverride = city.trim();
    _savePreferences();
    if (!_weatherEnabled) {
      setWeatherEnabled(true);
    } else {
      refreshWeather();
    }
  }

  void setWeatherUseFahrenheit(bool value) {
    _weatherUseFahrenheit = value;
    _savePreferences();
    notifyListeners();
  }

  void setSyncAtmosphereToWeather(bool value) {
    _syncAtmosphereToWeather = value;
    _savePreferences();
    if (value && _weatherSnapshot != null && _weatherSnapshot!.suggestedAtmosphereId != _atmosphereId) {
      selectAtmosphere(_weatherSnapshot!.suggestedAtmosphereId);
    } else {
      notifyListeners();
    }
  }

  void _startWeatherLoop() {
    _weatherTimer?.cancel();
    refreshWeather();
    _weatherTimer = Timer.periodic(const Duration(minutes: 20), (_) {
      if (_weatherEnabled) refreshWeather();
    });
  }

  Future<void> refreshWeather() async {
    if (!_weatherEnabled) return;
    _isLoadingWeather = true;
    _weatherError = null;
    notifyListeners();
    try {
      final snap = await WeatherService.fetchWeather(_weatherCityOverride);
      if (!_weatherEnabled) return;
      _weatherSnapshot = snap;
      _isLoadingWeather = false;
      _weatherError = null;
      if (_syncAtmosphereToWeather && snap.suggestedAtmosphereId != _atmosphereId) {
        selectAtmosphere(snap.suggestedAtmosphereId);
        return;
      }
      notifyListeners();
    } catch (e) {
      _isLoadingWeather = false;
      _weatherError = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  void selectTab(StudioTab tab) {
    _selectedTab = tab;
    if (tab != StudioTab.focus) {
      _zenModeActive = false;
    }
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void toggleZenMode() {
    _zenModeActive = !_zenModeActive;
    HapticFeedback.lightImpact();
    notifyListeners();
  }

  void selectAtmosphere(AtmosphereId id) {
    _atmosphereId = id;
    _mix = Atmosphere.forId(id).defaultMix;
    HapticFeedback.selectionClick();
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void setChannelValue(SoundChannel channel, double value) {
    _mix = _mix.withChannel(channel, value);
    if (!_isSoundPlaying && value > 0.02) {
      _isSoundPlaying = true;
    }
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void setPauseSoundWithTimer(bool value) {
    _pauseSoundWithTimer = value;
    _savePreferences();
    notifyListeners();
  }

  void setMasterVolume(double value) {
    _masterVolume = value.clamp(0.0, 1.0);
    if (!_isSoundPlaying && _masterVolume > 0.01) {
      _isSoundPlaying = true;
      _soundPausedByTimer = false;
    }
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void toggleSound() {
    _isSoundPlaying = !_isSoundPlaying;
    _soundPausedByTimer = false;
    HapticFeedback.lightImpact();
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void resetMixToAtmosphere() {
    _mix = atmosphere.defaultMix;
    HapticFeedback.mediumImpact();
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void saveMixPreset(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _savedMixPresets.insert(
      0,
      SavedMixPreset(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: trimmed,
        atmosphereId: _atmosphereId,
        mix: _mix,
      ),
    );
    HapticFeedback.mediumImpact();
    _savePreferences();
    notifyListeners();
  }

  void applySavedMixPreset(SavedMixPreset preset) {
    _atmosphereId = preset.atmosphereId;
    _mix = preset.mix;
    _isSoundPlaying = true;
    HapticFeedback.selectionClick();
    _syncAudio();
    _savePreferences();
    notifyListeners();
  }

  void deleteSavedMixPreset(String id) {
    _savedMixPresets.removeWhere((p) => p.id == id);
    _savePreferences();
    notifyListeners();
  }

  void previewChime() {
    HapticFeedback.mediumImpact();
    _bridge.playChime();
  }

  // MARK: - Timer

  void setIntention(String value) {
    _intention = value;
    notifyListeners();
  }

  void selectPreset(FocusPreset newPreset) {
    pauseTimer();
    _preset = newPreset;
    _showCompletionBanner = false;
    _suggestedBreakReady = false;
    if (newPreset.isStopwatch) {
      _elapsedOpenSeconds = 0;
      _totalSeconds = 0;
      _remainingSeconds = 0;
    } else {
      _totalSeconds = newPreset.defaultMinutes * 60;
      _remainingSeconds = _totalSeconds;
    }
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void setDurationMinutes(int minutes) {
    final clamped = minutes.clamp(5, 90);
    if (_preset.isStopwatch) {
      _preset = FocusPreset.pomodoro;
    }
    _totalSeconds = clamped * 60;
    _remainingSeconds = _totalSeconds;
    _showCompletionBanner = false;
    _suggestedBreakReady = false;
    notifyListeners();
  }

  void toggleTimer() {
    if (_isTimerRunning) {
      pauseTimer();
    } else {
      startTimer();
    }
  }

  void startTimer() {
    if (_isTimerRunning) return;
    if (!_preset.isStopwatch && _remainingSeconds <= 0) {
      _remainingSeconds = math.max(60, _totalSeconds);
    }
    _showCompletionBanner = false;
    _suggestedBreakReady = false;
    _isTimerRunning = true;
    if (_pauseSoundWithTimer && _soundPausedByTimer) {
      _isSoundPlaying = true;
      _soundPausedByTimer = false;
      _syncAudio();
    }
    HapticFeedback.mediumImpact();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tickSecond());
    notifyListeners();
  }

  void pauseTimer() {
    final wasRunning = _isTimerRunning;
    _isTimerRunning = false;
    _zenModeActive = false;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (wasRunning && _pauseSoundWithTimer && _isSoundPlaying) {
      _isSoundPlaying = false;
      _soundPausedByTimer = true;
      _syncAudio();
    }
    notifyListeners();
  }

  void resetTimer() {
    pauseTimer();
    _showCompletionBanner = false;
    _suggestedBreakReady = false;
    if (_preset.isStopwatch) {
      _elapsedOpenSeconds = 0;
    } else {
      _remainingSeconds = _totalSeconds;
    }
    HapticFeedback.lightImpact();
    notifyListeners();
  }

  void startSuggestedBreak() {
    selectPreset(FocusPreset.shortBreak);
    startTimer();
  }

  void completeSessionEarly() {
    final elapsed = _preset.isStopwatch ? _elapsedOpenSeconds : (_totalSeconds - _remainingSeconds);
    pauseTimer();
    if (elapsed >= 30) {
      _recordCompletedSession(elapsed);
    }
    _bridge.playChime();
    resetTimer();
  }

  void _tickSecond() {
    if (_preset.isStopwatch) {
      _elapsedOpenSeconds++;
      notifyListeners();
    } else {
      if (_remainingSeconds > 1) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _remainingSeconds = 0;
        pauseTimer();
        _recordCompletedSession(_totalSeconds);
        _bridge.playChime();
        HapticFeedback.heavyImpact();
        _showCompletionBanner = true;
        _suggestedBreakReady = _preset != FocusPreset.shortBreak;
        notifyListeners();
      }
    }
  }

  void _recordCompletedSession(int durationSeconds) {
    final title = _intention.trim().isEmpty ? '${_preset.title} Session' : _intention.trim();
    if (hasOnlySampleSessions) {
      _sessions = [];
    }
    _sessions.insert(
      0,
      FocusSessionRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        intention: title,
        durationSeconds: durationSeconds,
        atmosphereId: _atmosphereId,
        presetTitle: _preset.title,
        completedAt: DateTime.now(),
        isSample: false,
      ),
    );
    _saveSessions();
  }

  void clearHistory() {
    _sessions = [];
    _saveSessions();
    notifyListeners();
  }

  // MARK: - Parked Thoughts

  void addParkedThought(String text, {ThoughtTag tag = ThoughtTag.note}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _parkedThoughts.insert(
      0,
      ParkedThought(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: trimmed,
        tag: tag,
        createdAt: DateTime.now(),
      ),
    );
    HapticFeedback.lightImpact();
    _savePreferences();
    notifyListeners();
  }

  void promoteThoughtToIntention(ParkedThought thought) {
    _intention = thought.text;
    _selectedTab = StudioTab.focus;
    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  void toggleThoughtResolved(String id) {
    final idx = _parkedThoughts.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    _parkedThoughts[idx] = _parkedThoughts[idx].copyWith(isResolved: !_parkedThoughts[idx].isResolved);
    HapticFeedback.selectionClick();
    _savePreferences();
    notifyListeners();
  }

  void deleteParkedThought(String id) {
    _parkedThoughts.removeWhere((t) => t.id == id);
    _savePreferences();
    notifyListeners();
  }

  void clearResolvedThoughts() {
    _parkedThoughts.removeWhere((t) => t.isResolved);
    _savePreferences();
    notifyListeners();
  }

  // MARK: - Breathing

  void toggleBreathing() {
    if (_isBreathingActive) {
      _isBreathingActive = false;
      _syncAudio(breathModulation: 0.0);
    } else {
      _breathingStart = DateTime.now();
      _isBreathingActive = true;
    }
    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  void selectBreathingPattern(BreathingPattern pattern) {
    _breathingPattern = pattern;
    _breathingStart = DateTime.now();
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  double currentBreathScale(DateTime now) {
    final elapsed = math.max(0.0, now.difference(_breathingStart).inMilliseconds / 1000.0);
    final cycleDur = _breathingPattern.cycleDuration;
    var inCycle = elapsed % cycleDur;
    final phases = _breathingPattern.phases;
    var prevTarget = phases.last.targetScale;

    for (final phase in phases) {
      if (inCycle <= phase.durationSeconds) {
        final u = (inCycle / phase.durationSeconds).clamp(0.0, 1.0);
        final eased = 0.5 - 0.5 * math.cos(u * math.pi);
        return prevTarget + (phase.targetScale - prevTarget) * eased;
      }
      inCycle -= phase.durationSeconds;
      prevTarget = phase.targetScale;
    }
    return 0.34;
  }

  // MARK: - Audio & Meter

  void _syncAudio({double breathModulation = 0.0}) {
    _bridge.updateAudio(
      mix: _mix,
      masterVolume: _masterVolume,
      isMuted: !_isSoundPlaying,
      atmosphere: atmosphere,
      breathModulation: breathModulation,
    );
  }

  void _startMeterLoop() {
    _meterTimer?.cancel();
    _meterTimer = Timer.periodic(const Duration(milliseconds: 65), (_) async {
      final levels = await _bridge.getLevels();
      _liveAudioLevel = _liveAudioLevel * 0.62 + levels.rms * 0.38;
      _channelLevels = levels.channels;

      final targetBreath = _isBreathingActive ? currentBreathScale(DateTime.now()) : 0.0;
      if ((targetBreath - _lastBreathAudioSent).abs() > 0.015) {
        _lastBreathAudioSent = targetBreath;
        _syncAudio(breathModulation: targetBreath);
      }
      notifyListeners();
    });
  }

  // MARK: - Local JSON Persistence

  Future<void> _loadFromDisk() async {
    final dir = _storageDir;
    if (dir == null) return;

    try {
      final prefsFile = File('$dir/preferences.json');
      if (await prefsFile.exists()) {
        final map = jsonDecode(await prefsFile.readAsString()) as Map<String, dynamic>;
        _atmosphereId = AtmosphereId.fromName(map['atmosphereId'] as String?);
        _mix = SoundMix.fromJson(map['mix'] as Map<String, dynamic>?);
        _masterVolume = ((map['masterVolume'] as num?) ?? 0.72).toDouble().clamp(0.0, 1.0);
        _isSoundPlaying = (map['isSoundPlaying'] as bool?) ?? true;
        _pauseSoundWithTimer = (map['pauseSoundWithTimer'] as bool?) ?? true;
        _showAmbientClock = (map['showAmbientClock'] as bool?) ?? true;
        _weatherEnabled = (map['weatherEnabled'] as bool?) ?? false;
        _weatherCityOverride = (map['weatherCityOverride'] as String?) ?? '';
        _weatherUseFahrenheit = (map['weatherUseFahrenheit'] as bool?) ?? false;
        _syncAtmosphereToWeather = (map['syncAtmosphereToWeather'] as bool?) ?? false;
        _savedMixPresets = (map['savedMixPresets'] as List<dynamic>?)
                ?.map((e) => SavedMixPreset.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
        _parkedThoughts = (map['parkedThoughts'] as List<dynamic>?)
                ?.map((e) => ParkedThought.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
      }

      final sessionsFile = File('$dir/sessions.json');
      if (await sessionsFile.exists()) {
        final list = jsonDecode(await sessionsFile.readAsString()) as List<dynamic>;
        _sessions = list
            .map((e) => FocusSessionRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _savePreferences() async {
    final dir = _storageDir;
    if (dir == null) return;
    try {
      final file = File('$dir/preferences.json');
      await file.writeAsString(jsonEncode({
        'atmosphereId': _atmosphereId.name,
        'mix': _mix.toJson(),
        'masterVolume': _masterVolume,
        'isSoundPlaying': _isSoundPlaying,
        'pauseSoundWithTimer': _pauseSoundWithTimer,
        'showAmbientClock': _showAmbientClock,
        'weatherEnabled': _weatherEnabled,
        'weatherCityOverride': _weatherCityOverride,
        'weatherUseFahrenheit': _weatherUseFahrenheit,
        'syncAtmosphereToWeather': _syncAtmosphereToWeather,
        'savedMixPresets': _savedMixPresets.map((p) => p.toJson()).toList(),
        'parkedThoughts': _parkedThoughts.map((t) => t.toJson()).toList(),
      }));
    } catch (_) {}
  }

  Future<void> _saveSessions() async {
    final dir = _storageDir;
    if (dir == null) return;
    try {
      final file = File('$dir/sessions.json');
      await file.writeAsString(jsonEncode(_sessions.map((s) => s.toJson()).toList()));
    } catch (_) {}
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static List<FocusSessionRecord> _seedSampleSessions() {
    final now = DateTime.now();
    return [
      FocusSessionRecord(
        id: 'sample-1',
        intention: 'Morning creative deep dive',
        durationSeconds: 25 * 60,
        atmosphereId: AtmosphereId.alpineDawn,
        presetTitle: 'Focus',
        completedAt: DateTime(now.year, now.month, now.day, 9, 20),
        isSample: true,
      ),
      FocusSessionRecord(
        id: 'sample-2',
        intention: 'System architecture notes',
        durationSeconds: 50 * 60,
        atmosphereId: AtmosphereId.kyotoRain,
        presetTitle: 'Deep Work',
        completedAt: now.subtract(const Duration(days: 1, hours: 3)),
        isSample: true,
      ),
      FocusSessionRecord(
        id: 'sample-3',
        intention: 'Evening reading & synthesis',
        durationSeconds: 30 * 60,
        atmosphereId: AtmosphereId.midnightCabin,
        presetTitle: 'Focus',
        completedAt: now.subtract(const Duration(days: 2, hours: 1)),
        isSample: true,
      ),
      FocusSessionRecord(
        id: 'sample-4',
        intention: 'Interface polish pass',
        durationSeconds: 45 * 60,
        atmosphereId: AtmosphereId.nordicCoast,
        presetTitle: 'Deep Work',
        completedAt: now.subtract(const Duration(days: 3, hours: 4)),
        isSample: true,
      ),
    ];
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _meterTimer?.cancel();
    _clockTimer?.cancel();
    _weatherTimer?.cancel();
    super.dispose();
  }
}
