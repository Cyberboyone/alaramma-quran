# Alaramma Usman Birnin Kebbi Full Quran

Offline Flutter Android app with all 114 surahs recited by **Alaramma Usman Birnin Kebbi**. Adapted from the [haifan1](https://github.com/Cyberboyone/haifan1) reference app.

## Features

- 114 bundled offline OGG recitations (`assets/audio/surah_001.ogg` … `surah_114.ogg`)
- Arabic name, English name and surah number in the list
- Background playback with lock-screen / notification controls (`just_audio_background`)
- Resume position per surah, last played surah restored on startup
- Mini player, full player with seek, shuffle, repeat, previous/next
- Search by surah name or number, bookmark/favourite surahs
- Native AdMob banners every four surahs (Android)
- Scholar photo (`assets/images/scholar.jpg`, supplied by the user) in the header, player screen and launcher icon

## Audio conversion

The source MP3s came from `Untitled.zip` (`2/*.mp3`, files named `0001`–`0114 SAUTUS SUNNAH.mp3`). Mapping rules:

- `0001`–`0114` map to surahs 1–114.
- Surah **99** uses `SAUTUS SUNNAH_ADDU.mp3` (no numbered `0099` file existed).
- Surah **101** uses `0101 SAUTUS SUNNAH.mp3`; the `(1)` duplicate was dropped.
- `0096 SAUTUS SUINNAH.mp3` (typo) and files with double spaces were matched by their numeric prefix.

All files were encoded to mono Ogg Vorbis at ~24 kbps with `ffmpeg -ac 1 -c:a libvorbis -b:a 24k` (surah 99's short stereo source needed 32 kbps; Vorbis rejects a 24 kbps target for it). The source MP3s are low-bitrate speech, so this keeps the bundle close to the original ~228 MB instead of inflating it ~7x. Exact durations were probed with `ffprobe` and cached in `assets/data/durations.json` so the UI does not need to load 114 audio players just to show times.

## Build

This machine has no Flutter SDK, so builds are intended for GitHub Actions (`.github/workflows/build.yml`). On a machine with Flutter installed:

```powershell
flutter pub get
dart run flutter_launcher_icons
flutter test
flutter analyze
flutter build apk --release
```

The workflow produces debug APK, release APK and release AAB artifacts. A GitHub release can be published by running the workflow manually with a `release_tag` input. Release signing is optional via `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` secrets; without them the release build uses debug signing.

## AdMob

- App ID: `ca-app-pub-9529770421530115~7266470590` (`AndroidManifest.xml`)
- Banner unit: `ca-app-pub-9529770421530115/5913413364` (`lib/services/ads_service.dart` and `BannerAdView.kt`)

## Package

`com.nakudin.alarammaquran` (Android-only, matching the reference project).
