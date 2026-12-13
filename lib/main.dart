import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'data/surahs.dart';
import 'screens/home_screen.dart';
import 'services/ads_service.dart';
import 'services/duration_service.dart';
import 'services/favorites_service.dart';
import 'services/player_service.dart';
import 'services/progress_service.dart';
import 'theme/neumorphic.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId:
          'com.nakudin.alarammaquran.channel.audio',
      androidNotificationChannelName: 'Quran recitation',
      androidNotificationOngoing: true,
      // Keep the media service in the foreground while playback is paused and
      // between tracks. With the default (true) Android 12+ demotes the
      // service on the transient non-playing state at a track boundary and
      // then refuses to re-promote it from the background. While the screen
      // is locked that means the next surah never starts.
      androidStopForegroundOnPause: false,
    );
  } catch (e, stack) {
    // Do not swallow this: without the audio service there is no background
    // playback at all.
    debugPrint('JustAudioBackground.init failed: $e\n$stack');
  }

  await DurationService.instance.init();
  await ProgressService.instance.init();
  await FavoritesService.instance.init();

  final lastPlayedId = ProgressService.instance.lastPlayedSurahId;
  if (lastPlayedId != null) {
    final surah = surahById(lastPlayedId);
    if (surah != null) {
      PlayerService.instance.currentSurah = surah;
    }
  }

  try {
    await AdsService.instance.init();
  } catch (_) {}

  runApp(const QuranApp());
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alaramma Usman Birnin Kebbi Full Quran',
      debugShowCheckedModeBanner: false,
      locale: const Locale('en', 'GB'),
      supportedLocales: const [Locale('en', 'GB')],
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: AppColors.accent,
        scaffoldBackgroundColor: AppColors.background,
        brightness: Brightness.light,
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}
