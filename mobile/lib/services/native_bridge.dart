import 'package:flutter/services.dart';
import '../models/atmosphere.dart';

class AudioLevels {
  final double rms;
  final List<double> channels;

  const AudioLevels(this.rms, this.channels);

  static const zero = AudioLevels(0.0, [0, 0, 0, 0, 0, 0, 0]);
}

/// Bridges Flutter UI to the native Swift AVAudioEngine (iOS) and Kotlin AudioTrack (Android) DSP engines.
class SolsticeNativeBridge {
  static const MethodChannel _channel = MethodChannel('com.solstice.studio/native');

  Future<void> updateAudio({
    required SoundMix mix,
    required double masterVolume,
    required bool isMuted,
    required Atmosphere atmosphere,
    required double breathModulation,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateAudio', {
        'rain': mix.rain,
        'wind': mix.wind,
        'ocean': mix.ocean,
        'fire': mix.fire,
        'pad': mix.pad,
        'felt': mix.felt,
        'pulse': mix.pulse,
        'masterVolume': masterVolume,
        'isMuted': isMuted,
        'chords': atmosphere.chordProgression,
        'feltScale': atmosphere.feltScale,
        'breathModulation': breathModulation,
      });
    } on MissingPluginException {
      // Safe no-op in widget tests or unsupported platforms.
    } catch (_) {}
  }

  Future<void> playChime() async {
    try {
      await _channel.invokeMethod<void>('playChime');
    } catch (_) {}
  }

  Future<AudioLevels> getLevels() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getLevels');
      if (raw == null) return AudioLevels.zero;
      final rms = ((raw['rms'] as num?) ?? 0.0).toDouble();
      final list = (raw['channels'] as List<dynamic>?)
              ?.map((e) => ((e as num?) ?? 0.0).toDouble())
              .toList() ??
          const [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
      return AudioLevels(rms, list.length == 7 ? list : const [0, 0, 0, 0, 0, 0, 0]);
    } catch (_) {
      return AudioLevels.zero;
    }
  }

  Future<String?> getStoragePath() async {
    try {
      return await _channel.invokeMethod<String>('getStoragePath');
    } catch (_) {
      return null;
    }
  }
}
