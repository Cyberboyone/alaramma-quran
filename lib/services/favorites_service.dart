import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores bookmarked surah ids in SharedPreferences.
class FavoritesService {
  FavoritesService._();
  static final FavoritesService instance = FavoritesService._();

  final ValueNotifier<Set<String>> favoriteIds =
      ValueNotifier<Set<String>>(<String>{});

  SharedPreferences? _prefs;
  Future<void> _writeChain = Future.value();

  bool isFavorite(String id) => favoriteIds.value.contains(id);

  void toggle(String id) {
    final next = Set<String>.from(favoriteIds.value);
    if (!next.add(id)) next.remove(id);
    favoriteIds.value = next;
    _persist();
  }

  Future<SharedPreferences> get _preferences async {
    final cached = _prefs;
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    return prefs;
  }

  Future<void> init() async {
    try {
      final prefs = await _preferences;
      favoriteIds.value =
          prefs.getStringList('quran_favorites_v1')?.toSet() ?? <String>{};
    } catch (e) {
      debugPrint('FavoritesService: could not load favorites ($e)');
    }
  }

  /// Serializing writes prevents rapid toggles from committing stale sets.
  void _persist() {
    _writeChain = _writeChain.then((_) async {
      final prefs = await _preferences;
      await prefs.setStringList(
        'quran_favorites_v1',
        favoriteIds.value.toList(),
      );
    }).catchError((Object error) {
      debugPrint('FavoritesService: could not save favorites ($error)');
    });
  }
}
