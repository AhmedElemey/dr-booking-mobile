import 'package:flutter/material.dart';

import '../../features/favorites/presentation/favorites_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/appointments/presentation/appointment_details_screen.dart';
import '../../features/appointments/presentation/appointments_providers.dart';
import '../../features/appointments/presentation/appointments_screen.dart';
import '../../features/appointments/presentation/reschedule_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/complete_profile_screen.dart';
import '../../features/auth/presentation/otp_screen.dart';
import '../../features/auth/presentation/pending_otp.dart';
import '../../features/auth/presentation/phone_screen.dart';
import '../../features/booking/presentation/booking_providers.dart';
import '../../features/booking/presentation/booking_success_screen.dart';
import '../../features/booking/presentation/confirm_booking_screen.dart';
import '../../features/booking/presentation/pick_slot_screen.dart';
import '../../features/clinic_config/presentation/feature_unavailable_screen.dart';
import '../../features/clinic_signup/presentation/clinic_signup_screen.dart';
import '../../features/clinic_config/presentation/features_controller.dart';
import '../../features/doctor/presentation/doctor_profile_screen.dart';
import '../../features/family/presentation/family_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/payments/presentation/payment_flow.dart';
import '../../features/payments/presentation/payment_return_screen.dart';
import '../../features/records/presentation/records_screen.dart';
import '../../features/reviews/presentation/doctor_reviews_screen.dart';
import '../../features/waiting_list/presentation/waiting_list_screen.dart';
import '../../features/profile/presentation/language_select_screen.dart';
import '../../features/profile/presentation/settings_screen.dart';
import '../../features/search/domain/doctor_query.dart';
import '../../features/search/presentation/doctor_list_screen.dart';
import '../config/clinic_features.dart';
import '../push/push_service.dart';
import '../storage/local_settings.dart';
import 'app_shell.dart';
import 'safe_from.dart';
import '../../features/clinic/presentation/clinic_screen.dart';
import '../../shared/widgets/not_found_screen.dart';

/// Whether a location is only for signed-in patients. Everything up to the
/// confirm step is open to guests; the confirm screen asks for login itself.
/// When the clinic turns guest browsing off, only the login pages are open.
bool requiresAuth(String location, {bool guestBrowsing = true}) =>
    location.startsWith('/appointments') ||
    _patientOnly.any(location.startsWith) ||
    (!guestBrowsing && !_isLogin(location));

/// Pages of the signed-in patient's own data.
const _patientOnly = [
  '/family',
  '/favorites',
  '/waiting-list',
  '/records',
  '/payment-return',
];

/// The feature switch each phase 2 page depends on; a page whose feature is off
/// is not reachable (not even through a deep link).
/// The pages whose switch is a platform key and can be read from the
/// deployment's answer. The medical file, the waiting list and a doctor's
/// reviews are the patient's own data at a clinic, and a clinic override is
/// invisible in that answer, so those pages are left open here and show the
/// endpoint's own answer instead (entries, an empty state, or the API refusal).
bool _routeEnabled(String location, ClinicFeatures features) {
  if (location.startsWith('/family')) return features.familyAccounts;
  // «سجّل عيادتك» is the platform's switch: with it off the form is not
  // reachable, not even through a deep link.
  if (location.startsWith('/clinic-signup')) return features.clinicSignup;
  if (location.startsWith('/payment-return')) return features.onlinePayments;
  return true;
}

bool _isLogin(String location) =>
    location == '/login' || location == '/login/otp';

String _withFrom(String path, String from) =>
    Uri(path: path, queryParameters: {'from': from}).toString();

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run the redirect whenever the session changes (login, logout, expiry).
  final authChanged = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => authChanged.value++);
  // ...and whenever the clinic's feature switches change.
  ref.listen(featuresProvider, (_, _) => authChanged.value++);

  String? redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    final features = ref.read(featuresProvider);
    if (!features.mobileApp) {
      return location == '/unavailable' ? null : '/unavailable';
    }
    if (location == '/unavailable') return '/';
    // `<applicationId>://payment-return?paymentId=..&status=..` from the checkout.
    if (state.uri.hasScheme || state.uri.host.isNotEmpty) {
      final target = paymentReturnLocation(state.uri);
      if (target != null) return target;
    }
    if (!_routeEnabled(location, features)) return '/';
    if (!features.englishLanguage && location == '/language') return '/';
    // Without English there is nothing to choose: the app is Arabic.
    if (features.englishLanguage &&
        ref.read(localSettingsProvider).languageCode == null) {
      // First launch: the language step comes before the sign-in step, so the
      // link the patient opened travels with it instead of being dropped.
      return location == '/language'
          ? null
          : _withFrom('/language', state.uri.toString());
    }

    final auth = ref.read(authControllerProvider);
    if (auth.isLoading) {
      return location == '/splash'
          ? null
          : _withFrom('/splash', state.uri.toString());
    }
    if (location == '/splash') {
      return safeFrom(state.uri.queryParameters['from']) ?? '/';
    }

    final user = auth.value;
    if (user == null) {
      // A code was sent and never used: a reload (or a relaunch) goes back to the
      // code step instead of making the patient ask for a new one and wait out
      // the minute. Leaving the step clears it, so this cannot trap anyone.
      final pending = ref.read(pendingOtpProvider);
      if (pending != null &&
          location != '/login/otp' &&
          location != '/language' &&
          location != '/unavailable') {
        // The address the code was asked for travels with the code: coming back
        // to this step from another page (the browser's Back, a reload) must not
        // replace it with that page, or the patient lands there after the code
        // instead of where he was going.
        final from =
            safeFrom(pending.from) ??
            (location != '/' ? state.uri.toString() : null);
        return Uri(
          path: '/login/otp',
          queryParameters: {'phone': pending.phone, 'from': ?from},
        ).toString();
      }
      if (requiresAuth(location, guestBrowsing: features.guestBrowsing)) {
        return _withFrom('/login', state.uri.toString());
      }
    } else {
      final from = _isLogin(location)
          ? safeFrom(state.uri.queryParameters['from'])
          : null;
      if (!user.hasName) {
        if (location == '/profile/complete') return null;
        return _withFrom('/profile/complete', from ?? state.uri.toString());
      }
      if (location == '/profile/complete') {
        return safeFrom(state.uri.queryParameters['from']) ?? '/';
      }
      if (_isLogin(location)) return from ?? '/';
    }

    if (location == '/booking/confirm' &&
        ref.read(bookingDraftProvider) == null) {
      return '/';
    }
    if (location == '/booking/success' &&
        ref.read(lastBookingProvider) == null) {
      return '/';
    }
    return null;
  }

  // The address bar has to name the screen the patient is on. go_router leaves
  // an imperative `push` out of the URL unless this is on, so a doctor, a slot
  // picker or one visit kept the address of the screen underneath: the link
  // could not be shared or reloaded, and the browser's back button had no page
  // of its own to return to.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  final router = GoRouter(
    refreshListenable: authChanged,
    redirect: redirect,
    // An address that matches no screen gets the app's own page, in the app's
    // language: the router's default is a debug page that names the exception.
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: '/unavailable',
        builder: (context, state) => const AppUnavailableScreen(),
      ),
      GoRoute(
        path: '/language',
        builder: (context, state) =>
            LanguageSelectScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            PhoneScreen(from: state.uri.queryParameters['from']),
        routes: [
          GoRoute(
            path: 'otp',
            builder: (context, state) => OtpScreen(
              phone: state.uri.queryParameters['phone'] ?? '',
              from: state.uri.queryParameters['from'],
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/profile/complete',
        builder: (context, state) =>
            CompleteProfileScreen(from: state.uri.queryParameters['from']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/appointments',
                builder: (context, state) => const AppointmentsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => AppointmentDetailsScreen(
                      id: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'reschedule',
                        builder: (context, state) =>
                            RescheduleScreen(id: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/doctors',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return DoctorListScreen(
            initialQuery: DoctorQuery(
              specialtyId: q['specialtyId'],
              city: q['city'],
              region: q['region'],
              clinic: q['clinic'],
              insuranceProviderId: q['insuranceProviderId'],
              text: q['q'],
            ),
          );
        },
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) =>
                DoctorProfileScreen(slug: state.pathParameters['slug']!),
            routes: [
              GoRoute(
                path: 'slots',
                builder: (context, state) => PickSlotScreen(
                  slug: state.pathParameters['slug']!,
                  initialDate: state.uri.queryParameters['date'],
                ),
              ),
              GoRoute(
                path: 'reviews',
                builder: (context, state) =>
                    DoctorReviewsScreen(slug: state.pathParameters['slug']!),
              ),
            ],
          ),
        ],
      ),
      // «سجّل عيادتك»: open to a visitor with no account, which is who it is for.
      GoRoute(
        path: '/clinic-signup',
        builder: (context, state) => const ClinicSignupScreen(),
      ),
      GoRoute(
        path: '/clinics/:slug',
        builder: (context, state) =>
            ClinicScreen(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: '/family',
        builder: (context, state) => const FamilyScreen(),
      ),
      GoRoute(
        path: '/waiting-list',
        builder: (context, state) => const WaitingListScreen(),
      ),
      GoRoute(
        path: '/records',
        builder: (context, state) => const RecordsScreen(),
      ),
      GoRoute(
        path: '/payment-return',
        builder: (context, state) => PaymentReturnScreen(
          paymentId: state.uri.queryParameters['paymentId'],
        ),
      ),
      GoRoute(
        path: '/booking/confirm',
        builder: (context, state) => const ConfirmBookingScreen(),
      ),
      GoRoute(
        path: '/booking/success',
        builder: (context, state) => const BookingSuccessScreen(),
      ),
    ],
  );

  // A tapped notification opens its appointment (guests are sent to login first
  // by the redirect above).
  final taps = ref.read(pushServiceProvider).openedAppointmentIds.listen((id) {
    // The tap can land on a visit screen that is already open: re-read it
    // before showing it, the notification is about a change to it.
    ref.read(appointmentsRevisionProvider.notifier).bump();
    router.go('/appointments/$id');
  });

  ref.onDispose(() {
    taps.cancel();
    authChanged.dispose();
    router.dispose();
  });
  return router;
});
