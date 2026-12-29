import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_data.dart';

class AppRepository {
  AppRepository({
    SharedPreferences? preferences,
    FlutterSecureStorage? secureStorage,
  })  : _preferences = preferences,
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _dataKey = 'ooc_infinity.data';
  static const _apiKeyName = 'ooc_infinity.ai_api_key';

  final SharedPreferences? _preferences;
  final FlutterSecureStorage _secureStorage;

  Future<SharedPreferences> get _prefs async =>
      _preferences ?? SharedPreferences.getInstance();

  Future<AppData> load() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_dataKey);
    if (raw == null || raw.isEmpty) {
      final initial = AppData.initial();
      await save(initial);
      return initial;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final data = AppData.fromJson(
          decoded.map((key, value) => MapEntry(key.toString(), value)),
        );
        if (data.characters.isNotEmpty) return data;
      }
    } on FormatException {
      // Recover with a clean initial state; the malformed value is replaced on save.
    } on TypeError {
      // Recover from an incompatible older local state.
    }
    final initial = AppData.initial();
    await save(initial);
    return initial;
  }

  Future<void> save(AppData data) async {
    final prefs = await _prefs;
    await prefs.setString(_dataKey, jsonEncode(data.toJson()));
  }

  Future<String?> readApiKey() => _secureStorage.read(key: _apiKeyName);

  Future<void> saveApiKey(String apiKey) =>
      _secureStorage.write(key: _apiKeyName, value: apiKey.trim());

  Future<void> deleteApiKey() => _secureStorage.delete(key: _apiKeyName);
}
