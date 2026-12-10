import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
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
    if (!await repo.hasTokens()) return null;
    final user = (await repo.me()).toNullable();
    if (user != null && user.isPatient) {
      _registerPush();
      await _syncLanguage(user);
      return user;
    }
    return null;
  }

  /// Called after a successful OTP verification. Returns false when the account
  /// is a doctor/staff one: the patient app signs it straight back out.
  Future<bool> signIn(AppUser user) async {
    if (!user.isPatient) {
      await ref.read(authRepositoryProvider).clearTokens();
      return false;
    }
    state = AsyncData(user);
    _registerPush();
    await _syncLanguage(user);
    return true;
  }

  /// Name changed in profile completion or settings.
  void userUpdated(AppUser user) => state = AsyncData(user);

  Future<void> logout() async {
    await ref.read(pushRegistrarProvider).onLogout();
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }

  /// The server must confirm deletion before we clear the local session.
  ApiResult<void> deleteAccount() async {
    final result = await ref.read(profileRepositoryProvider).deleteAccount();
    if (result.isLeft()) return result;
    await ref.read(authRepositoryProvider).clearTokens();
    await ref.read(pushRegistrarProvider).onLogout(accountDeleted: true);
    state = const AsyncData(null);
    ref.invalidate(bookingDraftProvider);
    ref.invalidate(lastBookingProvider);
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
