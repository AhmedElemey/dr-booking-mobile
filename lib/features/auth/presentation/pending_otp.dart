import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_settings.dart';

/// A code that was sent and not used yet: the number it went to and when it was
/// asked for. Kept on the device so a reload of the page lands back on the code
/// step, and so the countdown knows how much of the minute is already gone
/// instead of starting over and refusing a resend.
class PendingOtp {
  const PendingOtp({required this.phone, required this.requestedAt, this.from});

  final String phone;
  final DateTime requestedAt;

  /// The address the patient was going to after signing in, when the code was
  /// asked for. It travels with the code because the code step can be reached
  /// again from another page (the browser's Back, a reload), and that page's
  /// address must not replace it.
  final String? from;

  /// Long enough to finish typing a code that arrived by SMS, short enough that
  /// yesterday's half-finished login does not greet the patient today.
  static const lifetime = Duration(minutes: 15);

  bool get isFresh => DateTime.now().difference(requestedAt) < lifetime;

  Duration get resendAfter {
    const window = Duration(seconds: 60);
    final elapsed = DateTime.now().difference(requestedAt);
    return elapsed >= window ? Duration.zero : window - elapsed;
  }
}

class PendingOtpNotifier extends Notifier<PendingOtp?> {
  @override
  PendingOtp? build() {
    final settings = ref.read(localSettingsProvider);
    final phone = settings.pendingOtpPhone;
    final at = settings.pendingOtpRequestedAt;
    if (phone == null || at == null) return null;
    final pending = PendingOtp(
      phone: phone,
      requestedAt: at,
      from: settings.pendingOtpFrom,
    );
    return pending.isFresh ? pending : null;
  }

  Future<void> remember(String phone, {String? from}) async {
    final now = DateTime.now();
    await ref
        .read(localSettingsProvider)
        .setPendingOtp(phone, requestedAt: now, from: from);
    state = PendingOtp(phone: phone, requestedAt: now, from: from);
  }

  Future<void> clear() async {
    await ref.read(localSettingsProvider).setPendingOtp(null);
    state = null;
  }
}

final pendingOtpProvider = NotifierProvider<PendingOtpNotifier, PendingOtp?>(
  PendingOtpNotifier.new,
);
