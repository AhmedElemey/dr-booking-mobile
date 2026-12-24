import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env_provider.dart';
import '../../../core/l10n/failure_messages.dart';
import '../../../core/config/brand_l10n.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../data/auth_repository.dart';
import '../domain/phone_number.dart';
import 'pending_otp.dart';

/// Step 1 of login: the patient's Egyptian mobile number.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, this.from});

  /// Where to return after login.
  final String? from;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;
  Timer? _errorTimer;

  /// The per-phone limit is one code a minute (the backend's
  /// `OtpPerPhonePerMinute`), so that is how long the message stays true.
  static const _rateLimitWindow = Duration(minutes: 1);

  @override
  void dispose() {
    _errorTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// The number changed, so a limit message about the previous one is stale.
  void _onEdited(String _) {
    _errorTimer?.cancel();
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final phone = PhoneNumber.normalize(_controller.text);
    if (phone == null) {
      setState(() => _error = l10n.phoneInvalid);
      return;
    }
    _errorTimer?.cancel();
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).requestOtp(phone);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _sending = false;
        _error = l10n.failureMessage(failure);
        // Clear it when the window it describes has passed, not only on the
        // next tap: a message that is no longer true is worse than none.
        if (failure.code == 'RATE_LIMITED') {
          _errorTimer?.cancel();
          _errorTimer = Timer(_rateLimitWindow, () {
            if (mounted) setState(() => _error = null);
          });
        }
      }),
      (devOtp) {
        setState(() => _sending = false);
        if (devOtp != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                key: const Key('devOtpToast'),
                content: Text(l10n.devOtpToast(devOtp)),
                duration: const Duration(seconds: 20),
              ),
            );
        }
        // Remembered on the device: a reload lands on the code step instead of
        // the number form, with the countdown already partly gone. The address
        // the patient is going to travels with it.
        ref
            .read(pendingOtpProvider.notifier)
            .remember(phone, from: widget.from);
        final from = widget.from;
        context.push(
          Uri(
            path: '/login/otp',
            queryParameters: {'phone': phone, 'from': ?from},
          ).toString(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        // Guests redirected here (e.g. from the appointments tab) have no back
        // stack, so give them a way back home instead of trapping them.
        leading: context.canPop()
            ? null
            : BackButton(onPressed: () => context.go('/')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ref.watch(envProvider).hostedTest) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const Key('demoBanner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      border: Border.all(color: AppColors.warningLine),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.loginDemoBanner,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.warningText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Icon(
                Icons.nightlight_round,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                l10n.phoneTitle(l10n.brandName),
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(l10n.phoneSubtitle, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 28),
              TextField(
                key: const Key('phoneField'),
                controller: _controller,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onChanged: _onEdited,
                decoration: InputDecoration(
                  labelText: l10n.phoneLabel,
                  hintText: l10n.phoneHint,
                  errorText: _error,
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('sendCode'),
                onPressed: _sending ? null : _submit,
                child: _sending
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.sendCode),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
