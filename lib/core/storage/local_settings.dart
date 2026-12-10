import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Non-secret, per-install settings (language choice, registered push token id,
/// last known feature switches).
class LocalSettings {
  LocalSettings(this._prefs);

  static const _languageKey = 'language';
  static const _deviceTokenIdKey = 'device_token_id';
  static const _featuresKey = 'features_json';
  static const _profileKey = 'profile_json';

  final SharedPreferences _prefs;

  /// `ar` / `en`, or null until the user picks one on first launch.
  String? get languageCode => _prefs.getString(_languageKey);
  Future<void> setLanguageCode(String code) =>
      _prefs.setString(_languageKey, code);

  /// Id returned by `PUT /me/device-tokens`, kept to unregister on logout.
  String? get deviceTokenId => _prefs.getString(_deviceTokenIdKey);
  Future<void> setDeviceTokenId(String? id) => id == null
      ? _prefs.remove(_deviceTokenIdKey)
      : _prefs.setString(_deviceTokenIdKey, id);

  /// The signed-in patient as last seen by the API, as JSON text. Read when a
  /// launch cannot reach the API, so the session survives a bad connection.
  String? get profileJson => _prefs.getString(_profileKey);
  Future<void> setProfileJson(String? json) => json == null
      ? _prefs.remove(_profileKey)
      : _prefs.setString(_profileKey, json);

  /// The last feature switches the API returned, as JSON text.
  String? get featuresJson => _prefs.getString(_featuresKey);
  Future<void> setFeaturesJson(String json) =>
      _prefs.setString(_featuresKey, json);
}

/// Overridden in bootstrap() once SharedPreferences has loaded.
final localSettingsProvider = Provider<LocalSettings>(
  (ref) => throw UnimplementedError('localSettingsProvider must be overridden'),
);
