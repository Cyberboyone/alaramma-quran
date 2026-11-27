import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores bookmarked surah ids in SharedPreferences.
class FavoritesService {
  FavoritesService._();
  static final FavoritesService instance = FavoritesService._();

  final ValueNotifier<Set<String>> favoriteIds =
      ValueNotifier<Set<String>>(<String>{});

  bool isFavorite(String id) => favoriteIds.value.contains(id);

  void toggle(String id) {
    final next = Set<String>.from(favoriteIds.value);
    if (!next.add(id)) next.remove(id);
    favoriteIds.value = next;
    _persist();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    favoriteIds.value = prefs.getStringList('quran_favorites_v1')?.toSet() ??
        <String>{};
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          'quran_favorites_v1', favoriteIds.value.toList());
    } catch (_) {}
  }
}
