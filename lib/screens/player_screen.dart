import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../data/surahs.dart';
import '../models/surah.dart';
import '../services/favorites_service.dart';
import '../services/player_service.dart';
import '../services/progress_service.dart';
import '../theme/neumorphic.dart';

class PlayerScreen extends StatefulWidget {
  final Surah surah;

  const PlayerScreen({super.key, required this.surah});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final _audio = PlayerService.instance;
  final _favorites = FavoritesService.instance;
  final _progressKey = GlobalKey();
  AudioPlayer get _player => _audio.player;

  /// The service owns the current surah, so the screen follows it when a
  /// track finishes or a skip button is pressed on the lock screen.
  Surah get _surah => _audio.currentSurah ?? widget.surah;

  int get _currentIndex {
    final index = surahs.indexWhere((s) => s.id == _surah.id);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _audio.tick.addListener(_rebuild);
    _openRequestedSurah();
  }

  @override
  void dispose() {
    _audio.tick.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  /// Opens a surah from the list, but never restarts one that is already
  /// loaded (e.g. when returning from the mini player).
  Future<void> _openRequestedSurah() async {
    final requested = widget.surah;
    final current = _audio.currentSurah;
    if (_audio.hasLoadedSource && current?.id == requested.id) return;

    await _audio.playSurah(
      requested,
      startAt: ProgressService.instance.lastPosition(requested.id),
    );
  }

  void _seekFromPosition(Offset globalPosition, double barWidth, int totalMs) {
    final box = _progressKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || barWidth <= 0) return;
    final localX = box.globalToLocal(globalPosition).dx;
    final ratio = (localX / barWidth).clamp(0.0, 1.0);
    _audio.seekTo(Duration(milliseconds: (totalMs * ratio).toInt()));
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final surah = _surah;
    final index = _currentIndex;
    final isFavorite = _favorites.isFavorite(surah.id);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final artworkSize =
                (constraints.maxHeight * 0.28).clamp(150.0, 220.0);
            return SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: constraints.maxHeight - 32),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          NeumorphicCircleButton(
                            icon: Icons.arrow_back,
                            size: 44,
                            iconSize: 22,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          Text(
                            'Now Reciting',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          NeumorphicCircleButton(
                            icon: isFavorite
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            size: 44,
                            iconSize: 22,
                            iconColor: isFavorite
                                ? AppColors.accent
                                : AppColors.textSecondary,
                            onTap: () {
                              _favorites.toggle(surah.id);
                              setState(() {});
                            },
                          ),
                        ],
                      ),

                      SizedBox(height: compact ? 20 : 32),

                      Neumorphic(
                        width: artworkSize,
                        height: artworkSize,
                        borderRadius: artworkSize / 2,
                        style: NeuStyle.raised,
                        intensity: 1.3,
                        child: Center(
                          child: Text(
                            surah.nameAr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: artworkSize * 0.18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: compact ? 16 : 26),

                      if (surah.scholarPhotoPath != null)
                        ClipOval(
                          child: Image.asset(
                            surah.scholarPhotoPath!,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.person,
                              color: AppColors.accent,
                              size: 40,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),

                      Text(
                        '${surah.number}. ${surah.nameEn}',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Full Quran',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        surah.scholarName,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const Spacer(),

                      // Progress bar with draggable thumb
                      StreamBuilder<Duration?>(
                        stream: _player.durationStream,
                        builder: (context, snapshot) {
                          final duration =
                              snapshot.data ?? surah.duration;
                          return StreamBuilder<Duration>(
                            stream: _player.positionStream,
                            builder: (context, posSnapshot) {
                              final position =
                                  posSnapshot.data ?? Duration.zero;
                              final totalMs = duration.inMilliseconds
                                  .clamp(1, double.infinity)
                                  .toInt();
                              final fraction =
                                  (position.inMilliseconds / totalMs)
                                      .clamp(0.0, 1.0);

                              return Column(
                                children: [
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final barWidth = constraints.maxWidth;
                                      final thumbX = (barWidth * fraction - 7)
                                          .clamp(0.0, barWidth - 14);
                                      return GestureDetector(
                                        key: _progressKey,
                                        onHorizontalDragStart: (details) =>
                                            _seekFromPosition(
                                                details.globalPosition,
                                                barWidth,
                                                totalMs),
                                        onHorizontalDragUpdate: (details) =>
                                            _seekFromPosition(
                                                details.globalPosition,
                                                barWidth,
                                                totalMs),
                                        onTapDown: (details) =>
                                            _seekFromPosition(
                                                details.globalPosition,
                                                barWidth,
                                                totalMs),
                                        child: SizedBox(
                                          height: 24,
                                          child: Stack(
                                            alignment:
                                                Alignment.centerLeft,
                                            children: [
                                              Positioned(
                                                top: 9,
                                                left: 0,
                                                right: 0,
                                                child: Container(
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.shadowDark
                                                        .withValues(
                                                            alpha: 0.4),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            3),
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                top: 9,
                                                left: 0,
                                                child: Container(
                                                  height: 6,
                                                  width: thumbX,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.accent,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            3),
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                left: thumbX,
                                                child: Container(
                                                  width: 14,
                                                  height: 14,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.accent,
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: AppColors.accent
                                                            .withValues(
                                                                alpha: 0.4),
                                                        blurRadius: 6,
                                                        spreadRadius: 1,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _formatDuration(position),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        _formatDuration(duration),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          StreamBuilder<bool>(
                            stream: _player.shuffleModeEnabledStream,
                            builder: (context, snapshot) {
                              final shuffleOn = snapshot.data ?? false;
                              return NeumorphicCircleButton(
                                icon: Icons.shuffle,
                                size: 48,
                                iconSize: 22,
                                iconColor: shuffleOn
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                                onTap: () =>
                                    _audio.setShuffleEnabled(!shuffleOn),
                              );
                            },
                          ),
                          NeumorphicCircleButton(
                            icon: Icons.skip_previous_rounded,
                            size: 64,
                            iconSize: 28,
                            onTap: _audio.playPrevious,
                          ),
                          StreamBuilder<PlayerState>(
                            stream: _player.playerStateStream,
                            builder: (context, snapshot) {
                              final playing =
                                  snapshot.data?.playing ?? false;
                              return NeumorphicCircleButton(
                                icon: playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 84,
                                iconSize: 40,
                                onTap: _audio.togglePlay,
                              );
                            },
                          ),
                          NeumorphicCircleButton(
                            icon: Icons.skip_next_rounded,
                            size: 64,
                            iconSize: 28,
                            onTap: _audio.playNext,
                          ),
                          StreamBuilder<LoopMode>(
                            stream: _player.loopModeStream,
                            builder: (context, snapshot) {
                              final loopMode =
                                  snapshot.data ?? LoopMode.off;
                              IconData icon;
                              Color? color;
                              switch (loopMode) {
                                case LoopMode.off:
                                  icon = Icons.repeat;
                                  color = AppColors.textSecondary;
                                  break;
                                case LoopMode.one:
                                  icon = Icons.repeat_one;
                                  color = AppColors.accent;
                                  break;
                                case LoopMode.all:
                                  icon = Icons.repeat;
                                  color = AppColors.accent;
                                  break;
                              }
                              return NeumorphicCircleButton(
                                icon: icon,
                                size: 48,
                                iconSize: 22,
                                iconColor: color,
                                onTap: _audio.cycleLoopMode,
                              );
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Text(
                        '${index + 1} / ${surahs.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
