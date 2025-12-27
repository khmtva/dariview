import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'medicine_provider.dart';

/// Провайдер для управления избранными лекарствами
class FavoritesProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  final Set<String> _favoriteIds = {};

  FavoritesProvider(this._prefs) {
    _loadFavorites();
  }

  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  bool isFavorite(String medicineId) {
    return _favoriteIds.contains(medicineId);
  }

  Future<void> toggleFavorite(String medicineId) async {
    if (_favoriteIds.contains(medicineId)) {
      _favoriteIds.remove(medicineId);
    } else {
      _favoriteIds.add(medicineId);
    }
    await _saveFavorites();
    notifyListeners();
  }

  Future<void> _loadFavorites() async {
    final favoritesJson = _prefs.getString('favorites');
    if (favoritesJson != null) {
      try {
        final List<dynamic> favorites = json.decode(favoritesJson);
        _favoriteIds.clear();
        _favoriteIds.addAll(favorites.cast<String>());
        notifyListeners();
      } catch (e) {
        // Ошибка при загрузке, начинаем с пустого списка
      }
    }
  }

  Future<void> _saveFavorites() async {
    final favoritesJson = json.encode(_favoriteIds.toList());
    await _prefs.setString('favorites', favoritesJson);
  }

  Future<void> clearFavorites() async {
    _favoriteIds.clear();
    await _saveFavorites();
    notifyListeners();
  }
}

