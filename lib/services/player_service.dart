import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../data/surahs.dart';
import '../models/surah.dart';
import 'progress_service.dart';

/// Singleton owning the global [AudioPlayer].
///
/// All 114 surahs are loaded as one playlist. That makes auto-advance,
/// shuffle, repeat and the lock-screen skip buttons work in one place instead
/// of pushing a new route for every track.
class PlayerService {
  PlayerService._() {
    player.positionStream.listen((position) => _lastPosition = position);
    player.currentIndexStream.listen(_onIndexChanged);
    player.playerStateStream.listen(_onPlayerState);
  }

  static final instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();

  int? _currentIndex;
  Surah? _currentSurah;
  bool _sourceLoaded = false;
  Duration _lastPosition = Duration.zero;
  Duration? _watchedPosition;

  int? get currentIndex => _currentIndex;

  Surah? get currentSurah => _currentSurah;
  set currentSurah(Surah? surah) {
    if (_currentSurah?.id == surah?.id) return;
    _currentSurah = surah;
    if (surah != null) {
      ProgressService.instance.setLastPlayed(surah.id);
    }
    _tick.value++;
  }

  bool get hasLoadedSource => _sourceLoaded;
  bool get isPlaying => player.playing;

  final ValueNotifier<int> _tick = ValueNotifier(0);
  ValueListenable<int> get tick => _tick;

  Timer? _saveTimer;

  void _onIndexChanged(int? index) {
    if (index == null || index < 0 || index >= surahs.length) return;
    if (_currentIndex != null && _currentIndex != index) {
      _persistPositionForIndex(_currentIndex!, _lastPosition);
    }
    _currentIndex = index;
    _lastPosition = Duration.zero;
    currentSurah = surahs[index];
  }

  void _onPlayerState(PlayerState state) {
    if (state.processingState != ProcessingState.completed) return;
    final index = _currentIndex;
    if (index != null && index >= 0 && index < surahs.length) {
      ProgressService.instance.clearPosition(surahs[index].id);
    }
    _lastPosition = Duration.zero;
  }

  ConcatenatingAudioSource _createPlaylist() {
    return ConcatenatingAudioSource(
      useLazyPreparation: true,
      children: [
        for (final surah in surahs)
          AudioSource.uri(
            Uri.parse('asset:///${surah.audioAssetPath}'),
            tag: MediaItem(
              id: surah.id,
              title: '${surah.number}. ${surah.nameEn}',
              artist: surah.scholarName,
              album: 'Alaramma Usman Birnin Kebbi Full Quran',
            ),
          ),
      ],
    );
  }

  /// A position saved right at the end of a file would make playback finish
  /// instantly, so treat the last two seconds as "start again".
  Duration _safeStart(Duration startAt, Surah surah) {
    if (startAt <= Duration.zero) return Duration.zero;
    final end = surah.duration;
    if (end > const Duration(seconds: 2) &&
        startAt >= end - const Duration(seconds: 2)) {
      return Duration.zero;
    }
    return startAt;
  }

  void _persistPositionForIndex(int index, Duration position) {
    if (index < 0 || index >= surahs.length || position <= Duration.zero) {
      return;
    }
    final surah = surahs[index];
    final end = surah.duration;
    if (end > const Duration(seconds: 2) &&
        position >= end - const Duration(seconds: 2)) {
      ProgressService.instance.clearPosition(surah.id);
      return;
    }
    ProgressService.instance.savePosition(surah.id, position);
  }

  /// Saves the position of the surah that is currently loaded before the
  /// service switches to another one.
  void saveCurrentPosition() {
    final index = _currentIndex;
    if (!_sourceLoaded || index == null) return;
    final position = _lastPosition > Duration.zero
        ? _lastPosition
        : player.position;
    _persistPositionForIndex(index, position);
  }

  Future<void> playSurah(Surah surah,
      {Duration startAt = Duration.zero}) async {
    saveCurrentPosition();
    currentSurah = surah;

    try {
      final index = surahs.indexWhere((s) => s.id == surah.id);
      final safeIndex = index < 0 ? 0 : index;
      final safeStart = _safeStart(startAt, surah);
      final needsReload = !_sourceLoaded ||
          _currentIndex != safeIndex ||
          player.processingState == ProcessingState.completed;

      if (needsReload) {
        await player.setAudioSource(
          _createPlaylist(),
          initialIndex: safeIndex,
          initialPosition: safeStart,
        );
        _sourceLoaded = true;
        _currentIndex = safeIndex;
        _lastPosition = safeStart;
      } else if (safeStart > Duration.zero) {
        await player.seek(safeStart);
        _lastPosition = safeStart;
      }

      await player.play();
      _tick.value++;
      _startAutoSave();
    } catch (e) {
      debugPrint('PlayerService: could not play ${surah.id} ($e)');
    }
  }

  /// Plays or pauses the current surah. After a cold start the playlist is
  /// loaded lazily and resumed from the saved position.
  Future<void> togglePlay() async {
    final surah = _currentSurah;
    if (surah == null) return;

    if (!_sourceLoaded) {
      await playSurah(
        surah,
        startAt: ProgressService.instance.lastPosition(surah.id),
      );
      return;
    }
    if (player.processingState == ProcessingState.completed) {
      await playSurah(surah);
      return;
    }

    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
    _tick.value++;
  }

  Future<void> playNext() async {
    if (!_sourceLoaded) return;
    saveCurrentPosition();
    try {
      await player.seekToNext();
    } catch (e) {
      debugPrint('PlayerService: seekToNext failed ($e)');
    }
    _tick.value++;
  }

  Future<void> playPrevious() async {
    if (!_sourceLoaded) return;
    if (_lastPosition > const Duration(seconds: 3)) {
      await seekTo(Duration.zero);
      return;
    }
    saveCurrentPosition();
    try {
      await player.seekToPrevious();
    } catch (e) {
      debugPrint('PlayerService: seekToPrevious failed ($e)');
    }
    _tick.value++;
  }

  Future<void> seekTo(Duration position) async {
    if (!_sourceLoaded) return;

    var target = position < Duration.zero ? Duration.zero : position;
    Duration? duration = player.duration;
    if ((duration == null || duration <= Duration.zero) &&
        _currentIndex != null &&
        _currentIndex! < surahs.length) {
      final metadataDuration = surahs[_currentIndex!].duration;
      if (metadataDuration > Duration.zero) duration = metadataDuration;
    }
    if (duration != null && duration > Duration.zero && target > duration) {
      target = duration;
    }

    await player.seek(target);
    _lastPosition = target;
    _tick.value++;
  }

  Future<void> setShuffleEnabled(bool enabled) async {
    await player.setShuffleModeEnabled(enabled);
    _tick.value++;
  }

  Future<void> cycleLoopMode() async {
    const modes = [LoopMode.off, LoopMode.all, LoopMode.one];
    final nextIndex = (modes.indexOf(player.loopMode) + 1) % modes.length;
    await player.setLoopMode(modes[nextIndex]);
    _tick.value++;
  }

  void _startAutoSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!player.playing) {
        _watchedPosition = null;
        return;
      }
      saveCurrentPosition();

      // If the platform reports "playing" but the position has not moved
      // between two ticks, the media service was probably demoted (or the
      // process frozen) while the screen was off. Log it so the cause shows
      // up in adb logcat instead of silently stalling at the track boundary.
      final position = player.position;
      final stalled = _watchedPosition == position &&
          player.processingState == ProcessingState.ready;
      _watchedPosition = position;
      if (stalled) {
        debugPrint('PlayerService: stalled at \${position.inSeconds}s '
            '(index=\${player.currentIndex}); media service may have been '
            'demoted while the screen was off');
      }
    });
  }

  void dispose() {
    _saveTimer?.cancel();
    player.dispose();
  }
}
