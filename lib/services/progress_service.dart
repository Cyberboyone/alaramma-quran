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

  SharedPreferences? _prefs;
  Future<void> _writeChain = Future.value();

  final ValueNotifier<bool> ready = ValueNotifier(false);

  bool get isLoaded => ready.value;

  int lastPositionMs(String surahId) => _positions[surahId] ?? 0;

  Duration lastPosition(String surahId) =>
      Duration(milliseconds: lastPositionMs(surahId));

  String? get lastPlayedSurahId => _lastPlayedId;

  Future<SharedPreferences> get _preferences async {
    final cached = _prefs;
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    return prefs;
  }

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
    try {
      final prefs = await _preferences;
      final raw = prefs.getString('quran_positions_v1');
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in map.entries) {
          final value = entry.value;
          if (value is num) {
            _positions[entry.key] = value.toInt();
          }
        }
      }
      _lastPlayedId = prefs.getString('quran_last_played_v1');
    } catch (e) {
      debugPrint('ProgressService: could not load progress ($e)');
    }
    ready.value = true;
  }

  /// Serializing writes prevents an older snapshot from overwriting a newer
  /// one when autosave, clearPosition and setLastPlayed overlap.
  void _persist() {
    _writeChain = _writeChain.then((_) async {
      final prefs = await _preferences;
      await prefs.setString(
        'quran_positions_v1',
        jsonEncode(Map<String, int>.from(_positions)),
      );
      final lastPlayedId = _lastPlayedId;
      if (lastPlayedId != null) {
        await prefs.setString('quran_last_played_v1', lastPlayedId);
      }
    }).catchError((Object error) {
      debugPrint('ProgressService: could not save progress ($error)');
    });
  }
}
