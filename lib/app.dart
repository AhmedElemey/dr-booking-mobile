import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/brand_l10n.dart';
import 'core/config/env.dart';
import 'core/config/env_provider.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/locale_controller.dart';
import 'core/push/push_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/appointments/presentation/appointments_providers.dart';
import 'features/clinic_config/presentation/features_controller.dart';
import 'features/payments/presentation/payment_flow.dart';

/// The largest system text size the app draws. A phone set to a bigger one
/// gets this size instead of clipped screens.
const maxTextScale = 1.6;

class MoonlightApp extends ConsumerStatefulWidget {
  const MoonlightApp({super.key});

  @override
  ConsumerState<MoonlightApp> createState() => _MoonlightAppState();
}

class _MoonlightAppState extends ConsumerState<MoonlightApp>
    with WidgetsBindingObserver {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<ForegroundPush>? _foregroundPush;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foregroundPush = ref
        .read(pushServiceProvider)
        .foregroundMessages
        .listen(_showForegroundPush);
  }

  @override
  void dispose() {
    _foregroundPush?.cancel();
    _bannerTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// A push that arrives while the app is open is not shown by the system, so
  /// show it as a banner that opens its appointment.
  void _showForegroundPush(ForegroundPush push) {
    // A push about a visit means the visit changed under the patient (the clinic
    // cancelled it or moved it): re-read it even if the banner is never tapped,
    // or the card underneath keeps saying "Confirmed".
    if (push.appointmentId != null) {
      ref.read(appointmentsRevisionProvider.notifier).bump();
    }
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    final appointmentId = push.appointmentId;
    // The body is written by the clinic's server in the clinic's language, not
    // the patient's, so a push about an appointment is announced with a line
    // the app can localize; anything else falls back to the server's text.
    final text = appointmentId == null ? push.text : _appointmentUpdatedLabel();
    if (text == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          action: appointmentId == null
              ? null
              : SnackBarAction(
                  label: _viewLabel(),
                  onPressed: () => ref
                      .read(routerProvider)
                      .go('/appointments/$appointmentId'),
                ),
        ),
      );
    // A banner that carries an action never times out while accessible
    // navigation is on: Flutter leaves it for the reader to dismiss. With that
    // setting the confirmation banner stayed over the screen for as long as the
    // app stayed open, so give it a life of its own, long enough to read and act
    // on.
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 8), () {
      _messengerKey.currentState?.hideCurrentSnackBar();
    });
  }

  /// The line that announces a push about an appointment, in the chosen locale.
  String _appointmentUpdatedLabel() {
    final chosen = ref.read(localeProvider);
    final locale = AppLocalizations.supportedLocales.firstWhere(
      (supported) => supported.languageCode == chosen.languageCode,
      orElse: () => AppLocalizations.supportedLocales.first,
    );
    return lookupAppLocalizations(locale).pushAppointmentUpdated;
  }

  /// The scaffold messenger sits above the app's localizations, so the label
  /// is looked up from the chosen locale directly.
  String _viewLabel() {
    final chosen = ref.read(localeProvider);
    final locale = AppLocalizations.supportedLocales.firstWhere(
      (supported) => supported.languageCode == chosen.languageCode,
      orElse: () => AppLocalizations.supportedLocales.first,
    );
    return lookupAppLocalizations(locale).pushViewAction;
  }

  /// The clinic may have switched features while the app was in the background,
  /// and a payment started in the browser may have settled (the checkout's
  /// return link does not always reach the app, so it is read back here).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(featuresProvider.notifier).refresh();
      ref.read(paymentFlowProvider.notifier).refreshPending();
      // The clinic can cancel or move a visit while the app is away. A card
      // that still says "Confirmed" for a visit that no longer exists is worse
      // than the brief spinner a re-read costs.
      ref.read(appointmentsRevisionProvider.notifier).bump();
    }
  }

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(envProvider);
    return MaterialApp.router(
      scaffoldMessengerKey: _messengerKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).brandName,
      debugShowCheckedModeBanner: env.flavor == AppFlavor.dev,
      theme: buildTheme(),
      builder: (context, child) {
        // The patient's system text size is honoured up to 1.6x, and smaller
        // sizes are left alone. Above 1.6x the fixed-height parts of the
        // screens (strips, cards, headers) clip instead of growing, so the app
        // caps the scale once, here, rather than every layout defending
        // itself.
        final content = _content(context, child, env);
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: maxTextScale,
          child: content,
        );
      },
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }

  Widget _content(BuildContext context, Widget? child, Env env) {
    if (!env.useMockApi || !const bool.fromEnvironment('DESIGN_PREVIEW')) {
      return child ?? const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Material(
          color: scheme.tertiaryContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                'DESIGN PREVIEW | Synthetic fixtures only | No real bookings or payments',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onTertiaryContainer,
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child ?? const SizedBox.shrink()),
      ],
    );
  }
}
