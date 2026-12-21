import 'package:flutter/services.dart';

/// Kräftige, „körperliche“ Vibrationen für das Durchdrücken einer Tablette.
///
/// Nutzt die Android-Vibrations-API mit Wellenformen und Stärkestufen (Kanal in
/// `MainActivity.kt`). Klappt das nicht, wird auf Flutters einfache Haptik zurückgefallen.
class Haptics {
  const Haptics._();

  static const _ch = MethodChannel('mymedz/haptics');

  static Future<void> _wave(List<int> timings, List<int> amplitudes, {required void Function() fallback}) async {
    try {
      await _ch.invokeMethod('waveform', {'timings': timings, 'amplitudes': amplitudes});
    } catch (_) {
      fallback();
    }
  }

  /// Daumen drückt auf die Folie: Druck baut sich über [hold] auf – ein knirschendes,
  /// immer stärker werdendes Rütteln mit kurzen Rucken, wie Folie unter Spannung.
  static Future<void> pressStart(Duration hold) {
    final total = hold.inMilliseconds;
    final timings = <int>[];
    final amps = <int>[];
    var t = 0;
    var i = 0;
    while (t < total - 20) {
      final p = t / total; // 0..1
      // Grundrauschen, das ansteigt …
      final base = (40 + 150 * p * p).round();
      // … unterbrochen von kurzen „Knacksern“ alle paar Segmente
      final crackle = i % 4 == 3;
      final seg = crackle ? 14 : 26;
      timings.add(seg);
      amps.add(crackle ? (base + 70).clamp(0, 255) : base);
      // winzige Pause: lässt es ruckeln statt gleichmäßig brummen
      timings.add(crackle ? 10 : 6);
      amps.add(0);
      t += seg + (crackle ? 10 : 6);
      i++;
    }
    return _wave(timings, amps, fallback: HapticFeedback.mediumImpact);
  }

  /// Zeitplan des Finales (ms ab Reißen), damit die Animation im Takt mitruckeln kann.
  static const finaleJolts = [(start: 85, end: 215), (start: 305, end: 475)];
  static const finaleDuration = Duration(milliseconds: 480);

  /// Die Folie reißt, die Tablette fällt durch: kurzes Knacken, dann als Finale
  /// zwei lange Ruckler in voller Stärke mit deutlicher Pause dazwischen.
  static Future<void> crack() => _wave(
    //   Knack  Pause  RUCK  Pause  RUCK
    [0, 25, 60, 130, 90, 170],
    [0, 255, 0, 255, 0, 255],
    fallback: () async {
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 85));
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 220));
      HapticFeedback.heavyImpact();
    },
  );

  /// Daumen zu früh losgelassen: Druck weg, kurzes weiches Nachfedern.
  static Future<void> release() => _wave([0, 18], [0, 60], fallback: HapticFeedback.selectionClick);

  static Future<void> cancel() async {
    try {
      await _ch.invokeMethod('cancel');
    } catch (_) {}
  }
}
