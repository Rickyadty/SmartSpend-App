import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';

/// Persists optional on-device settings such as Gemini API key override.
class SettingsStorage {
  SettingsStorage({required this._prefs});

  static const String _geminiApiKeyPref = 'smartspend_gemini_api_key';

  final SharedPreferences _prefs;

  String get savedGeminiApiKey =>
      (_prefs.getString(_geminiApiKeyPref) ?? '').trim();

  /// Effective Gemini API key (on-device override first, then `--dart-define`).
  String get effectiveGeminiApiKey {
    final saved = savedGeminiApiKey;
    if (saved.isNotEmpty) {
      return saved;
    }
    return AppConfig.geminiApiKey.trim();
  }

  bool get isGeminiConfigured => effectiveGeminiApiKey.isNotEmpty;

  Future<void> setGeminiApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _prefs.remove(_geminiApiKeyPref);
    } else {
      await _prefs.setString(_geminiApiKeyPref, trimmed);
    }
  }
}
