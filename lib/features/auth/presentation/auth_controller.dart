import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/storage/local_settings.dart';
import '../../../core/push/push_registrar.dart';
import '../../../core/network/failure.dart';
import '../../appointments/presentation/appointments_providers.dart';
import '../../booking/presentation/booking_providers.dart';
import '../../family/presentation/family_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../../records/presentation/records_screen.dart';
import '../../waiting_list/presentation/waiting_list_providers.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';

/// The signed-in patient, or null for a guest. Loading while the stored session
/// is being restored at launch.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repo = ref.read(authRepositoryProvider);
    final settings = ref.read(localSettingsProvider);
    if (!await repo.hasTokens()) {
      await settings.setProfileJson(null);
      return null;
    }
    final user = (await repo.me()).toNullable();
    if (user != null && user.isPatient) {
      await settings.setProfileJson(jsonEncode(user.toJson()));
      _registerPush();
      await _syncLanguage(user);
      return user;
    }
    // The interceptor clears the tokens only when the refresh token itself was
    // refused, and that is a real sign-out.
    if (!await repo.hasTokens()) {
      await settings.setProfileJson(null);
      return null;
    }
    // Otherwise the clinic could not be reached: a timeout, a 5xx, no network at
    // launch. The tokens are still good, so the patient stays signed in on the
    // profile this device saw last instead of being dropped to guest.
    final last = _lastKnownUser(settings.profileJson);
    if (last != null) return last;
    return null;
  }

  AppUser? _lastKnownUser(String? json) {
    if (json == null) return null;
    try {
      final user = AppUser.fromJson(jsonDecode(json) as Map<String, dynamic>);
      return user.isPatient ? user : null;
    } on Object {
      // A copy this build cannot read is no worse than no copy at all.
      return null;
    }
  }

  /// Called after a successful OTP verification. Returns false when the account
  /// is a doctor/staff one: the patient app signs it straight back out.
  Future<bool> signIn(AppUser user) async {
    if (!user.isPatient) {
      await ref.read(authRepositoryProvider).clearTokens();
      await ref.read(localSettingsProvider).setProfileJson(null);
      return false;
    }
    await ref
        .read(localSettingsProvider)
        .setProfileJson(jsonEncode(user.toJson()));
    state = AsyncData(user);
    _registerPush();
    await _syncLanguage(user);
    return true;
  }

  /// Name changed in profile completion or settings.
  void userUpdated(AppUser user) {
    unawaited(
      ref.read(localSettingsProvider).setProfileJson(jsonEncode(user.toJson())),
    );
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(pushRegistrarProvider).onLogout();
    await ref.read(authRepositoryProvider).logout();
    await ref.read(localSettingsProvider).setProfileJson(null);
    state = const AsyncData(null);
  }

  /// The server must confirm deletion before we clear the local session.
  ApiResult<void> deleteAccount() async {
    final result = await ref.read(profileRepositoryProvider).deleteAccount();
    if (result.isLeft()) return result;
    await ref.read(authRepositoryProvider).clearTokens();
    // The deleted account's name and phone must not stay on the device: the
    // cached profile is what a launch without the API falls back to.
    await ref.read(localSettingsProvider).setProfileJson(null);
    await ref.read(pushRegistrarProvider).onLogout(accountDeleted: true);
    state = const AsyncData(null);
    ref.invalidate(bookingDraftProvider);
    ref.invalidate(lastBookingProvider);
    ref.invalidate(lastBookingPricesHiddenProvider);
    ref.invalidate(appointmentListProvider);
    ref.invalidate(appointmentProvider);
    ref.invalidate(familyMembersProvider);
    ref.invalidate(recordsProvider);
    ref.invalidate(waitingListProvider);
    return result;
  }

  /// The refresh token was rejected: back to guest, tokens already cleared.
  void sessionExpired() {
    if (state.isLoading) return;
    unawaited(ref.read(localSettingsProvider).setProfileJson(null));
    state = const AsyncData(null);
  }

  /// The language picked on the first screen, or from the header, is the
  /// patient's real preference: the profile follows it, because server-side
  /// messages (push and SMS) are written in the profile language. Best effort:
  /// a failed update never blocks sign-in.
  Future<void> _syncLanguage(AppUser user) async {
    final local = ref.read(localeProvider).languageCode;
    if (local == user.preferredLanguage) return;
    final profile = ref.read(profileRepositoryProvider);
    await profile.updateMe(preferredLanguage: local);
  }

  void _registerPush() {
    // Fire and forget: push problems must never block the UI.
    ref.read(pushRegistrarProvider).onLogin().ignore();
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
