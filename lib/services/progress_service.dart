import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the last playback position per surah so recitation resumes where
/// it was left off, even after the app is killed.
class ProgressService {
  ProgressService._();
  static final ProgressService instance = ProgressService._();

  final Map<String, int> _positions = {};
  String? _lastPlayedId;

  final ValueNotifier<bool> ready = ValueNotifier(false);

  bool get isLoaded => ready.value;

  int lastPositionMs(String surahId) => _positions[surahId] ?? 0;

  Duration lastPosition(String surahId) =>
      Duration(milliseconds: lastPositionMs(surahId));

  String? get lastPlayedSurahId => _lastPlayedId;

  void savePosition(String surahId, Duration position) {
    final ms = position.inMilliseconds;
    if (ms > 0) {
      _positions[surahId] = ms;
      _persist();
    }
  }

  /// Forgets a saved position, e.g. when a surah has been fully played.
  void clearPosition(String surahId) {
    if (_positions.remove(surahId) != null) {
      _persist();
    }
  }

  void setLastPlayed(String surahId) {
    if (_lastPlayedId != surahId) {
      _lastPlayedId = surahId;
      _persist();
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString('quran_positions_v1');
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in map.entries) {
          _positions[entry.key] = (entry.value as num).toInt();
        }
      }
    } catch (_) {}
    _lastPlayedId = prefs.getString('quran_last_played_v1');
    ready.value = true;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('quran_positions_v1', jsonEncode(_positions));
      if (_lastPlayedId != null) {
        await prefs.setString('quran_last_played_v1', _lastPlayedId!);
      }
    } catch (_) {}
  }
}
