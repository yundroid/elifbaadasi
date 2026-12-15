import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user_progress_model.dart';

/// Çocuğun ilerlemesini cihazda (offline) kalıcı olarak saklar.
class StorageService {
  StorageService(this._prefs);

  static const _progressKey = 'elifba.progress.v1';

  final SharedPreferences _prefs;

  static Future<StorageService> create() async =>
      StorageService(await SharedPreferences.getInstance());

  UserProgress loadProgress() {
    final raw = _prefs.getString(_progressKey);
    if (raw == null) return const UserProgress();
    try {
      return UserProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Bozuk veri uygulamayı kilitlemesin; temiz bir başlangıç yap.
      return const UserProgress();
    }
  }

  Future<void> saveProgress(UserProgress progress) =>
      _prefs.setString(_progressKey, jsonEncode(progress.toJson()));

  Future<void> clear() => _prefs.remove(_progressKey);
}
