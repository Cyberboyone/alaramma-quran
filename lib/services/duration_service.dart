import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../data/surahs.dart';

/// Loads the pre-computed durations of the bundled OGG files.
///
/// The map is generated at conversion time into
/// `assets/data/durations.json` so startup does not have to probe 114 files
/// with an audio player (which was slow in the reference app).
class DurationService {
  DurationService._();
  static final DurationService instance = DurationService._();

  final Map<String, Duration> _cache = {};
  final ValueNotifier<bool> durationsReady = ValueNotifier(false);

  bool get isLoaded => durationsReady.value;

  Duration? durationFor(String audioAssetPath) => _cache[audioAssetPath];

  Future<void> init() async {
    try {
      final raw = await rootBundle.loadString('assets/data/durations.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in map.entries) {
        final value = entry.value;
        if (value is num && value > 0) {
          _cache[entry.key] = Duration(milliseconds: value.toInt());
        }
      }
      _applyCache();
      durationsReady.value = true;
    } catch (e) {
      debugPrint('DurationService: could not load durations ($e)');
    }
  }

  void _applyCache() {
    for (final surah in surahs) {
      final real = _cache[surah.audioAssetPath];
      if (real != null && real > Duration.zero) {
        surah.duration = real;
      }
    }
  }
}
