import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/surahs.dart';
import '../models/surah.dart';
import '../services/ads_service.dart';
import '../services/duration_service.dart';
import '../services/favorites_service.dart';
import '../theme/neumorphic.dart';
import '../widgets/mini_player.dart';
import '../widgets/surah_card.dart';
import 'player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _favorites = FavoritesService.instance;
  final _searchController = TextEditingController();
  String _query = '';
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    DurationService.instance.durationsReady.addListener(_rebuild);
    _favorites.favoriteIds.addListener(_rebuild);
    AdsService.instance.adsAllowed.addListener(_rebuild);
  }

  @override
  void dispose() {
    DurationService.instance.durationsReady.removeListener(_rebuild);
    _favorites.favoriteIds.removeListener(_rebuild);
    AdsService.instance.adsAllowed.removeListener(_rebuild);
    _searchController.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  List<Surah> get _visibleSurahs {
    final q = _query.trim().toLowerCase();
    return surahs.where((surah) {
      if (_favoritesOnly && !_favorites.isFavorite(surah.id)) return false;
      if (q.isEmpty) return true;
      final number = surah.number.toString();
      return surah.nameEn.toLowerCase().contains(q) ||
          surah.nameAr.contains(_query.trim()) ||
          q == number ||
          q == number.padLeft(2, '0') ||
          q == surah.id;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleSurahs;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Alaramma Usman Birnin Kebbi',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Full Quran · ${surahs.length} surahs · offline audio',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ClipOval(
                    child: Image.asset(
                      'assets/images/scholar.jpg',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const NeumorphicCircleButton(
                        icon: Icons.person_outline,
                        size: 44,
                        iconSize: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  NeumorphicCircleButton(
                    icon: Icons.privacy_tip_outlined,
                    size: 38,
                    iconSize: 19,
                    iconColor: AppColors.textSecondary,
                    onTap: AdsService.instance.showPrivacyOptions,
                  ),
                  const SizedBox(width: 4),
                  NeumorphicCircleButton(
                    icon: _favoritesOnly
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                    size: 44,
                    iconSize: 22,
                    iconColor: _favoritesOnly
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    onTap: () =>
                        setState(() => _favoritesOnly = !_favoritesOnly),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Search box
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Neumorphic(
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Search surah by name or number',
                    hintStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.textSecondary,
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    _favoritesOnly
                        ? 'Saved surahs (${visible.length})'
                        : '${visible.length} Surahs',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        _favoritesOnly
                            ? 'No saved surahs yet. Tap the bookmark icon on a surah.'
                            : 'No surah matches your search.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final surah = visible[index];
                        final showBanner = (index + 1) % 4 == 0 &&
                            index < visible.length - 1;
                        return Column(
                          children: [
                            SurahCard(
                              surah: surah,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PlayerScreen(surah: surah),
                                  ),
                                );
                              },
                            ),
                            if (showBanner &&
                                !kIsWeb &&
                                Platform.isAndroid &&
                                AdsService.instance.adsAllowed.value)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: SizedBox(
                                  height: 60,
                                  child: AndroidView(
                                    viewType: AdsService.bannerViewType,
                                    creationParams: {
                                      'index': index,
                                      'bannerAdUnitId':
                                          AdsService.bannerAdUnitId,
                                    },
                                    creationParamsCodec:
                                        const StandardMessageCodec(),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),

            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}
