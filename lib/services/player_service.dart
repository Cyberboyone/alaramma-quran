import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/surah.dart';
import 'progress_service.dart';

/// Singleton owning the global [AudioPlayer] so the mini player and the full
/// player screen always share the same playback state.
class PlayerService {
  PlayerService._();
  static final instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();

  Surah? _currentSurah;
  Surah? get currentSurah => _currentSurah;
  set currentSurah(Surah? surah) => _currentSurah = surah;

  bool _sourceLoaded = false;
  bool get hasLoadedSource => _sourceLoaded;

  bool get isPlaying => player.playing;

  final ValueNotifier<int> _tick = ValueNotifier(0);
  ValueListenable<int> get tick => _tick;

  Timer? _saveTimer;

  Future<void> playSurah(Surah surah,
      {Duration startAt = Duration.zero}) async {
    _currentSurah = surah;
    ProgressService.instance.setLastPlayed(surah.id);
    try {
      await _loadSource(surah);
      if (startAt > Duration.zero) await player.seek(startAt);
      await player.play();
      _tick.value++;
      _startAutoSave();
    } catch (e) {
      debugPrint('PlayerService: could not play ${surah.id} ($e)');
    }
  }

  /// Plays or pauses the current surah. After a cold start the source is
  /// loaded lazily and resumed from the saved position.
  Future<void> togglePlay() async {
    final surah = _currentSurah;
    if (surah == null) return;
    if (player.playing) {
      await player.pause();
      return;
    }
    if (_sourceLoaded) {
      await player.play();
      return;
    }
    final saved = ProgressService.instance.lastPosition(surah.id);
    await playSurah(surah, startAt: saved);
  }

  Future<void> _loadSource(Surah surah) async {
    await player.setAudioSource(
      AudioSource.uri(
        Uri.parse('asset:///${surah.audioAssetPath}'),
        tag: MediaItem(
          id: surah.id,
          title: '${surah.number}. ${surah.nameEn}',
          artist: surah.scholarName,
          album: 'Alaramma Usman Birnin Kebbi Full Quran',
        ),
      ),
    );
    _sourceLoaded = true;
  }

  void markSourceUnloaded() => _sourceLoaded = false;

  void _startAutoSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (player.playing &&
          _currentSurah != null &&
          player.position > Duration.zero) {
        ProgressService.instance.savePosition(
          _currentSurah!.id,
          player.position,
        );
      }
    });
  }

  void dispose() {
    _saveTimer?.cancel();
    player.dispose();
  }
}
