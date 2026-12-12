import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/l10n/failure_messages.dart';
import '../../../core/config/brand_l10n.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/network/failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/auth_repository.dart';
import '../domain/phone_number.dart';
import 'auth_controller.dart';
import 'pending_otp.dart';

/// Step 2 of login: the 6-digit code. On success the router's auth redirect
/// moves on (to the profile form for new users, otherwise back to `from`).
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, this.from});

  final String phone;

  /// Where to continue after login (the screen that asked for it).
  final String? from;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _resendSeconds = 60;

  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _secondsLeft = _resendSeconds;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // A reload keeps the code step: the minute starts from when the code was
    // actually sent, so a code asked for a moment ago is not made to wait again.
    final pending = ref.read(pendingOtpProvider);
    _startTimer(
      from: pending?.resendAfter ?? const Duration(seconds: _resendSeconds),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer({Duration from = const Duration(seconds: _resendSeconds)}) {
    _timer?.cancel();
    // Rounded up: a code asked for a moment ago still reads "60", not "59".
    setState(
      () => _secondsLeft = (from.inMilliseconds / 1000).ceil().clamp(
        0,
        _resendSeconds,
      ),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) timer.cancel();
      setState(() => _secondsLeft = _secondsLeft - 1);
    });
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    final code = PhoneNumber.toAsciiDigits(_controller.text.trim());
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l10n.otpInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(authRepositoryProvider)
        .verifyOtp(widget.phone, code);
    if (!mounted) return;
    final login = result.toNullable();
    if (login == null) {
      setState(() {
        _busy = false;
        _error = l10n.failureMessage(
          result.fold((f) => f, (_) => const Failure(code: Failure.unknown)),
        );
      });
      // A refused code is spent. Clearing it and putting the cursor back means
      // the next one can be typed straight away instead of the patient having
      // to select the six digits that failed and delete them first.
      _controller.clear();
      _focus.requestFocus();
      return;
    }
    // The code is spent: nothing is pending any more.
    await ref.read(pendingOtpProvider.notifier).clear();
    final accepted = await ref
        .read(authControllerProvider.notifier)
        .signIn(login.user);
    if (!mounted) return;
    if (!accepted) {
      // A doctor/staff number: this app is for patients.
      setState(() {
        _busy = false;
        _error = l10n.errForbidden(l10n.brandName);
      });
      return;
    }
    // Navigate explicitly: a router refresh only sees the base location when
    // this screen was pushed on top of another one.
    final from = widget.from;
    context.go(
      login.user.hasName
          ? (from ?? '/')
          : Uri(
              path: '/profile/complete',
              queryParameters: {'from': ?from},
            ).toString(),
    );
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(authRepositoryProvider)
        .requestOtp(widget.phone);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() => _error = l10n.failureMessage(failure)),
      (devOtp) {
        setState(() => _error = null);
        ref.read(pendingOtpProvider.notifier).remember(widget.phone);
        _startTimer();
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PopScope(
      // Leaving the step by any route (back button, gesture, change number)
      // gives up the code: do not drag the patient back here on the next launch.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) ref.read(pendingOtpProvider.notifier).clear();
      },
      child: Scaffold(
        appBar: AppBar(
          // Deep-linked guests have no back stack; never trap them here.
          leading: context.canPop()
              ? null
              : BackButton(
                  onPressed: () {
                    // Leaving the step gives up the code: do not drag the patient
                    // back here on the next launch.
                    ref.read(pendingOtpProvider.notifier).clear();
                    context.go('/');
                  },
                ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.otpTitle, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: l10n
                            .otpSubtitle('__PHONE__')
                            .split('__PHONE__')
                            .first,
                      ),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            widget.phone,
                            key: const Key('otpPhone'),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                      ),
                      TextSpan(
                        text: l10n
                            .otpSubtitle('__PHONE__')
                            .split('__PHONE__')
                            .last,
                      ),
                    ],
                  ),
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final digits = PhoneNumber.toAsciiDigits(_controller.text);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 56,
                          child: Stack(
                            children: [
                              // Six boxes are the picture; the real field sits on
                              // top, invisible, and takes the typing and autofill.
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (var i = 0; i < 6; i++) ...[
                                      if (i > 0) const SizedBox(width: 8),
                                      _OtpBox(
                                        digit: i < digits.length
                                            ? _localDigit(context, digits[i])
                                            : '',
                                        active: i == digits.length.clamp(0, 5),
                                        error: _error != null,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Positioned.fill(
                                child: TextField(
                                  key: const Key('otpField'),
                                  controller: _controller,
                                  focusNode: _focus,
                                  autofocus: true,
                                  keyboardType: TextInputType.number,
                                  textDirection: TextDirection.ltr,
                                  maxLength: 6,
                                  showCursor: false,
                                  enableInteractiveSelection: false,
                                  autofillHints: const [
                                    AutofillHints.oneTimeCode,
                                  ],
                                  style: const TextStyle(
                                    color: Colors.transparent,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9٠-٩]'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value.length == 6 && !_busy) _verify();
                                  },
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(top: 8),
                            child: Text(
                              _error!,
                              key: const Key('otpError'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('verifyCode'),
                  onPressed: _busy ? null : _verify,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.verify),
                ),
                const SizedBox(height: 8),
                Center(
                  child: _secondsLeft > 0
                      ? Text(
                          l10n.resendIn(_secondsLeft),
                          style: theme.textTheme.bodyMedium,
                        )
                      : TextButton(
                          key: const Key('resendCode'),
                          onPressed: _resend,
                          child: Text(l10n.resendCode),
                        ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () {
                      ref.read(pendingOtpProvider.notifier).clear();
                      context.canPop() ? context.pop() : context.go('/login');
                    },
                    child: Text(l10n.changeNumber),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The typed digit in the app language's digits (Arabic-Indic in Arabic).
String _localDigit(BuildContext context, String digit) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toString())
        .format(int.parse(digit));

/// One of the six code boxes: 48x56, active one outlined in the primary colour.
class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.digit,
    required this.active,
    required this.error,
  });

  final String digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: error
              ? AppColors.danger
              : active
              ? AppColors.primary
              : AppColors.inputBorder,
          width: active || error ? 2 : 1,
        ),
      ),
      // Decoration only: the real field carries the code for assistive tech.
      // Six single-digit nodes are read out as stray numbers, and on web with
      // the accessibility tree on, updating them steals the field's focus at
      // the fourth character so a hand-typed code never completes.
      child: ExcludeSemantics(
        child: Text(
          digit,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
