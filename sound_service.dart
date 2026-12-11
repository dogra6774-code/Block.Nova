import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// 100% Offline ASMR Sound & Haptic Engine (No external MP3 files required!)
class SoundService {
  static final SoundService instance = SoundService._();
  SoundService._();

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  final List<AudioPlayer> _pool = List.generate(4, (_) => AudioPlayer());
  int _poolIdx = 0;

  late final Map<String, Uint8List> _sounds = {
    'pickup': _generateTone(freqStart: 380, freqEnd: 560, durationMs: 65, volume: 0.35),
    'place': _generateTone(freqStart: 220, freqEnd: 140, durationMs: 85, volume: 0.50, squareMix: 0.2),
    'clear': _generateChord([523.25, 659.25, 783.99], durationMs: 240, volume: 0.45),
    'combo': _generateChord([587.33, 739.99, 880.00, 1174.66], durationMs: 360, volume: 0.55),
    'splash': _generateTone(freqStart: 110, freqEnd: 440, durationMs: 650, volume: 0.40),
    'click': _generateTone(freqStart: 620, freqEnd: 500, durationMs: 40, volume: 0.25),
    'win': _generateArpeggio([523.25, 659.25, 783.99, 1046.50], stepMs: 90, volume: 0.50),
    'fail': _generateArpeggio([392.00, 349.23, 311.13, 261.63], stepMs: 120, volume: 0.45),
    'tick': _generateTone(freqStart: 900, freqEnd: 700, durationMs: 25, volume: 0.28),
    'booster': _generateTone(freqStart: 300, freqEnd: 950, durationMs: 180, volume: 0.45),
  };

  Future<void> play(String key) async {
    if (!soundEnabled) return;
    final bytes = _sounds[key];
    if (bytes == null) return;
    try {
      final player = _pool[_poolIdx % _pool.length];
      _poolIdx++;
      await player.stop();
      await player.play(BytesSource(bytes));
    } catch (_) {}
  }

  void hapticLight() {
    if (hapticsEnabled) HapticFeedback.lightImpact();
  }

  void hapticMedium() {
    if (hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void hapticHeavy() {
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  Uint8List _generateTone({
    required double freqStart,
    required double freqEnd,
    required int durationMs,
    double volume = 0.4,
    double squareMix = 0.0,
  }) {
    const int sampleRate = 22050;
    final int numSamples = (sampleRate * durationMs / 1000).round();
    final samples = Int16List(numSamples);
    double phase = 0.0;
    for (int i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final freq = freqStart + (freqEnd - freqStart) * t;
      phase += 2 * pi * freq / sampleRate;
      final env = sin(pi * t).clamp(0.0, 1.0) * (1.0 - t * 0.4);
      final sine = sin(phase);
      final sq = sine >= 0 ? 1.0 : -1.0;
      final val = (sine * (1 - squareMix) + sq * squareMix) * env * volume;
      samples[i] = (val * 32767).round().clamp(-32768, 32767);
    }
    return _encodeWav(samples, sampleRate);
  }

  Uint8List _generateChord(List<double> freqs, {required int durationMs, double volume = 0.45}) {
    const int sampleRate = 22050;
    final int numSamples = (sampleRate * durationMs / 1000).round();
    final samples = Int16List(numSamples);
    for (int i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final env = (1.0 - t) * (t < 0.05 ? t / 0.05 : 1.0);
      double sum = 0;
      for (final f in freqs) {
        sum += sin(2 * pi * f * (i / sampleRate));
      }
      final val = (sum / freqs.length) * env * volume;
      samples[i] = (val * 32767).round().clamp(-32768, 32767);
    }
    return _encodeWav(samples, sampleRate);
  }

  Uint8List _generateArpeggio(List<double> freqs, {required int stepMs, double volume = 0.45}) {
    const int sampleRate = 22050;
    final int stepSamples = (sampleRate * stepMs / 1000).round();
    final int totalSamples = stepSamples * freqs.length;
    final samples = Int16List(totalSamples);
    for (int n = 0; n < freqs.length; n++) {
      final f = freqs[n];
      for (int i = 0; i < stepSamples; i++) {
        final t = i / stepSamples;
        final env = (1.0 - t * 0.85) * (t < 0.08 ? t / 0.08 : 1.0);
        final val = sin(2 * pi * f * (i / sampleRate)) * env * volume;
        samples[n * stepSamples + i] = (val * 32767).round().clamp(-32768, 32767);
      }
    }
    return _encodeWav(samples, sampleRate);
  }

  Uint8List _encodeWav(Int16List samples, int sampleRate) {
    final int dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);
    void writeStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }
    writeStr(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    writeStr(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);
    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
