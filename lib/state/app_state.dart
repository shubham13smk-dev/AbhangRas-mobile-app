import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

/// User settings and personal data, saved on the device.
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _english = _prefs.getBool(_kEnglish) ?? false;
    // Older builds stored a reader-only "night" flag; carry it over.
    _themeMode = _prefs.getString(_kTheme) ?? ((_prefs.getBool(_kNight) ?? false) ? 'dark' : 'system');
    _fontScale = _prefs.getDouble(_kFont) ?? 1.0;
    _favourites = (_prefs.getStringList(_kFav) ?? []).toList();
    _verseFavourites = (_prefs.getStringList(_kVerseFav) ?? []).toList();
    _recent = (_prefs.getStringList(_kRecent) ?? []).toList();
    _recentSearches = (_prefs.getStringList(_kSearches) ?? []).toList();
    final pl = _prefs.getString(_kPlaylists);
    _playlists = pl == null
        ? []
        : (jsonDecode(pl) as List).map((e) => Playlist.fromJson(e)).toList();
  }

  static const _kEnglish = 'english',
      _kNight = 'night',
      _kTheme = 'themeMode',
      _kFont = 'fontScale',
      _kFav = 'favourites',
      _kVerseFav = 'verseFavourites',
      _kRecent = 'recent',
      _kSearches = 'recentSearches',
      _kPlaylists = 'playlists';

  final SharedPreferences _prefs;

  late bool _english;
  late String _themeMode; // 'system' | 'light' | 'dark'
  late double _fontScale;
  late List<String> _favourites, _verseFavourites, _recent, _recentSearches;
  late List<Playlist> _playlists;

  // ---- Language ----
  bool get english => _english;
  void setEnglish(bool v) {
    _english = v;
    _prefs.setBool(_kEnglish, v);
    notifyListeners();
  }

  // ---- Theme (whole app) ----
  /// 'system' follows the phone's setting; 'light' / 'dark' are explicit choices.
  String get themeMode => _themeMode;
  void setThemeMode(String mode) {
    _themeMode = mode;
    _prefs.setString(_kTheme, mode);
    notifyListeners();
  }

  /// Flip to the opposite of what is currently shown.
  void toggleDark({required bool currentlyDark}) => setThemeMode(currentlyDark ? 'light' : 'dark');

  static const minFont = 0.8, maxFont = 1.8;
  double get fontScale => _fontScale;
  void changeFont(double delta) {
    _fontScale = (_fontScale + delta).clamp(minFont, maxFont);
    _prefs.setDouble(_kFont, _fontScale);
    notifyListeners();
  }

  // ---- Favourites ----
  List<String> get favourites => List.unmodifiable(_favourites);
  bool isFavourite(String id) => _favourites.contains(id);
  void toggleFavourite(String id) {
    _favourites.contains(id) ? _favourites.remove(id) : _favourites.insert(0, id);
    _prefs.setStringList(_kFav, _favourites);
    notifyListeners();
  }

  /// [newIndex] is already adjusted for the removed item (onReorderItem).
  void reorderFavourites(int oldIndex, int newIndex) {
    final id = _favourites.removeAt(oldIndex);
    _favourites.insert(newIndex, id);
    _prefs.setStringList(_kFav, _favourites);
    notifyListeners();
  }

  // ---- Saved shlokas / charans ("songId#verseIndex") ----
  static String verseKey(String songId, int index) => '$songId#$index';
  List<String> get verseFavourites => List.unmodifiable(_verseFavourites);
  bool isVerseFavourite(String songId, int index) =>
      _verseFavourites.contains(verseKey(songId, index));
  void toggleVerseFavourite(String songId, int index) {
    final k = verseKey(songId, index);
    _verseFavourites.contains(k) ? _verseFavourites.remove(k) : _verseFavourites.insert(0, k);
    _prefs.setStringList(_kVerseFav, _verseFavourites);
    notifyListeners();
  }

  // ---- Recently read ----
  List<String> get recent => List.unmodifiable(_recent);
  void markRead(String id) {
    _recent
      ..remove(id)
      ..insert(0, id);
    if (_recent.length > 20) _recent.removeLast();
    _prefs.setStringList(_kRecent, _recent);
    notifyListeners();
  }

  // ---- Recent searches ----
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  void addSearch(String q) {
    q = q.trim();
    if (q.isEmpty) return;
    _recentSearches
      ..remove(q)
      ..insert(0, q);
    if (_recentSearches.length > 8) _recentSearches.removeLast();
    _prefs.setStringList(_kSearches, _recentSearches);
    notifyListeners();
  }

  // ---- Playlists (संच) ----
  List<Playlist> get playlists => List.unmodifiable(_playlists);

  Playlist createPlaylist(String name) {
    final p = Playlist(DateTime.now().microsecondsSinceEpoch.toString(), name.trim(), []);
    _playlists.add(p);
    _savePlaylists();
    return p;
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    _savePlaylists();
  }

  void toggleInPlaylist(String playlistId, String songId) {
    final p = _playlists.firstWhere((p) => p.id == playlistId);
    p.songIds.contains(songId) ? p.songIds.remove(songId) : p.songIds.add(songId);
    _savePlaylists();
  }

  void _savePlaylists() {
    _prefs.setString(_kPlaylists, jsonEncode(_playlists.map((p) => p.toJson()).toList()));
    notifyListeners();
  }
}
