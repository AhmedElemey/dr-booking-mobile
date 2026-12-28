import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Non-secret, per-install settings (language choice, registered push token id,
/// last known feature switches).
class LocalSettings {
  LocalSettings(this._prefs);

  static const _languageKey = 'language';
  static const _deviceTokenIdKey = 'device_token_id';
  static const _featuresKey = 'features_json';
  static const _pendingOtpPhoneKey = 'pending_otp_phone';
  static const _pendingOtpAtKey = 'pending_otp_at';
  static const _pendingOtpFromKey = 'pending_otp_from';
  static const _profileKey = 'profile_json';
  static const _clinicSignupBannerKey = 'clinic_signup_banner_dismissed';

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

  /// The number a code was last sent to, and when, so a reload lands back on
  /// the code step instead of the number form.
  String? get pendingOtpPhone => _prefs.getString(_pendingOtpPhoneKey);

  /// The address the patient was going to after signing in, when the code was
  /// asked for. Null when the sign-in was not on the way to another page.
  String? get pendingOtpFrom => _prefs.getString(_pendingOtpFromKey);
  DateTime? get pendingOtpRequestedAt {
    final at = _prefs.getInt(_pendingOtpAtKey);
    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  Future<void> setPendingOtp(
    String? phone, {
    DateTime? requestedAt,
    String? from,
  }) async {
    if (phone == null) {
      await _prefs.remove(_pendingOtpPhoneKey);
      await _prefs.remove(_pendingOtpAtKey);
      await _prefs.remove(_pendingOtpFromKey);
      return;
    }
    await _prefs.setString(_pendingOtpPhoneKey, phone);
    await _prefs.setInt(
      _pendingOtpAtKey,
      (requestedAt ?? DateTime.now()).millisecondsSinceEpoch,
    );
    if (from == null) {
      await _prefs.remove(_pendingOtpFromKey);
    } else {
      await _prefs.setString(_pendingOtpFromKey, from);
    }
  }

  /// The «هل أنت طبيب؟» banner was closed on this device: it is the visitor's
  /// own choice and it does not come back.
  bool get clinicSignupBannerDismissed =>
      _prefs.getBool(_clinicSignupBannerKey) ?? false;
  Future<void> dismissClinicSignupBanner() =>
      _prefs.setBool(_clinicSignupBannerKey, true);

  /// The last feature switches the API returned, as JSON text.
  String? get featuresJson => _prefs.getString(_featuresKey);
  Future<void> setFeaturesJson(String json) =>
      _prefs.setString(_featuresKey, json);
}

/// Overridden in bootstrap() once SharedPreferences has loaded.
final localSettingsProvider = Provider<LocalSettings>(
  (ref) => throw UnimplementedError('localSettingsProvider must be overridden'),
);
