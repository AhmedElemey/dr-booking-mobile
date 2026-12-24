import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/booking_step_header.dart';
import '../../../shared/widgets/clinic_chip.dart';
import '../../profile/presentation/place_labels.dart';
import 'booking_limits.dart';

import '../../../core/format/arabic_digits.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/clinic_time.dart';
import '../../../core/l10n/failure_messages.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/network/failure.dart';
import '../../../shared/domain/clinic.dart';
import '../../../shared/widgets/input_formatters.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/domain/appointment.dart';
import '../domain/referral_source.dart';
import '../../appointments/presentation/appointments_providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../../doctor/presentation/doctor_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../../family/presentation/booking_for_picker.dart';
import '../../insurance/domain/insurance.dart';
import '../../profile/data/profile_repository.dart';
import '../../promotions/domain/promotion.dart';
import '../../promotions/presentation/coupon_field.dart';
import '../../promotions/presentation/promotions_providers.dart';
import '../domain/booking_draft.dart';
import '../domain/booking_issue.dart';
import 'booking_providers.dart';

/// Booking step 2: summary, optional visit type and note. Guests can reach this
/// screen; they are asked to sign in only when they confirm.
class ConfirmBookingScreen extends ConsumerStatefulWidget {
  const ConfirmBookingScreen({super.key});

  @override
  ConsumerState<ConfirmBookingScreen> createState() =>
      _ConfirmBookingScreenState();
}

class _ConfirmBookingScreenState extends ConsumerState<ConfirmBookingScreen> {
  final _note = TextEditingController();
  final _memberNumber = TextEditingController();
  ServiceItem? _service;
  FamilyMember? _member;
  AppointmentMode _mode = AppointmentMode.inPerson;
  bool _useInsurance = false;
  InsuranceProvider? _insurer;
  String _couponCode = '';
  CouponValidation? _coupon;
  late final SelectedCoupon? _savedCoupon = ref.read(selectedCouponProvider);

  /// The picked offer's code, only when it belongs to the clinic being booked:
  /// a code for another clinic is never put in front of the patient here.
  String? get _initialCoupon =>
      couponAppliesToClinic(
        _savedCoupon,
        ref.read(bookingDraftProvider)?.doctor.clinic?.id,
      )
      ? _savedCoupon!.code
      : null;
  bool _booking = false;
  String? _error;

  /// The patient's name, asked for in this step when the account has none: the
  /// API refuses a booking from a nameless account (PATIENT_NAME_REQUIRED), so
  /// the step that books is the step that must ask.
  final _name = TextEditingController();
  bool _needsName = false;

  /// The insurance fields were left empty when the patient sent the request.
  /// The message is shown inside the insurance card, where the missing fields
  /// are, not only at the bottom of the scrolling body.
  bool _insuranceError = false;

  /// «عرفتنا منين» (F10): optional, so it starts empty and the booking goes through without it.
  String? _referral;
  final _insuranceCardKey = GlobalKey();

  /// Set when the API refused them, so the stale doctor data is not offered again.
  bool _videoRefused = false;
  final _refusedInsurers = <String>{};

  @override
  void initState() {
    super.initState();
    // A guest signs in from this step, and the router rebuilds it from scratch
    // on the way back, so what he had already picked is read from the draft.
    final draft = ref.read(bookingDraftProvider);
    _note.text = draft?.note ?? '';
    _service = draft?.service;
    _referral = draft?.referralSource;
    _couponCode = draft?.couponCode ?? '';
    _mode = draft?.mode ?? AppointmentMode.inPerson;
    _useInsurance = draft?.useInsurance ?? false;
    _insurer = draft?.insurer;
    _memberNumber.text = draft?.insuranceMemberNumber ?? '';
    _member = draft?.familyMember;
    final user = ref.read(authControllerProvider).value;
    _needsName = user != null && !user.hasName;
    _name.text = user?.fullName ?? '';
  }

  /// Writes this step's own answers into the draft, so the sign-in detour a
  /// guest takes from here does not lose them.
  void _keepConfirmStep() {
    final notifier = ref.read(bookingDraftProvider.notifier);
    notifier.keepConfirmStep(
      service: _service,
      note: _note.text,
      referralSource: _referral,
      couponCode: _couponCode,
    );
  }

  /// Writes the visit details into the draft, for the same reason.
  void _keepVisitDetails() {
    final notifier = ref.read(bookingDraftProvider.notifier);
    notifier.keepVisitDetails(
      mode: _mode,
      useInsurance: _useInsurance,
      insurer: _insurer,
      insuranceMemberNumber: _memberNumber.text,
      familyMember: _member,
    );
  }

  @override
  void dispose() {
    _note.dispose();
    _memberNumber.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Price before any discount: the treatment's, else the consultation fee.
  num? _price(BookingDraft draft) =>
      _service?.priceEgp ?? draft.doctor.consultationFeeEgp;

  Future<void> _confirm() async {
    final draft = ref.read(bookingDraftProvider);
    if (draft == null) return;
    final l10n = AppLocalizations.of(context);
    // The booking is for one doctor's clinic, so that clinic answers for the features it decides.
    final features = readEffectiveFeatures(ref, draft.doctor.clinic?.id);
    final insurer = _insurer;
    final number = _memberNumber.text.trim();
    if (features.insurance &&
        _useInsurance &&
        (insurer == null || number.isEmpty)) {
      // Say it where the patient is looking: the missing fields are in the
      // insurance card, so the message goes there and the card is scrolled
      // into view instead of the request looking like a dead button.
      setState(() {
        _insuranceError = true;
        _error = null;
      });
      final card = _insuranceCardKey.currentContext;
      if (card != null) {
        await Scrollable.ensureVisible(
          card,
          duration: const Duration(milliseconds: 200),
          alignment: 0.1,
        );
      }
      return;
    }
    if (_needsName && _member == null) {
      final name = _name.text.trim();
      if (name.length < 2) {
        setState(() => _error = l10n.nameRequired);
        return;
      }
      if (nameIsOnlyDigits(name)) {
        setState(() => _error = l10n.familyNameNotANumber);
        return;
      }
      setState(() {
        _booking = true;
        _error = null;
      });
      // The booking is made against the account, so the name goes to the
      // account first and only then to the booking.
      final saved = await ref
          .read(profileRepositoryProvider)
          .updateMe(fullName: name);
      if (!mounted) return;
      final savedUser = saved.toNullable();
      if (savedUser == null) {
        setState(() {
          _booking = false;
          _error = saved.fold(
            (f) => l10n.failureMessage(f),
            (_) => l10n.errUnknown,
          );
        });
        return;
      }
      ref.read(authControllerProvider.notifier).userUpdated(savedUser);
      setState(() {
        _needsName = false;
        _booking = false;
      });
    }
    setState(() {
      _booking = true;
      _error = null;
    });
    // A code the API already refused is not sent again.
    final sendCoupon =
        features.promotions &&
        _couponCode.isNotEmpty &&
        (_coupon == null || _coupon!.valid);
    final result = await ref
        .read(appointmentsRepositoryProvider)
        .book(
          slotId: draft.slot.id,
          serviceId: _service?.id,
          note: _note.text,
          familyMemberId: features.familyAccounts ? _member?.id : null,
          mode:
              features.videoConsultation &&
                  draft.doctor.offersVideo &&
                  !_videoRefused
              ? _mode
              : null,
          insurance: features.insurance && _useInsurance && insurer != null
              ? InsuranceChoice(providerId: insurer.id, memberNumber: number)
              : null,
          couponCode: sendCoupon ? _couponCode : null,
          referralSource: features.referralSource ? _referral : null,
        );
    if (!mounted) return;
    final failure = result.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) {
      final issue = BookingIssue.from(failure);
      setState(() {
        _booking = false;
        _error = switch (issue) {
          BookingIssue.mode => l10n.errBookingModeRefused,
          BookingIssue.insuranceProvider => l10n.errBookingInsurerRefused,
          BookingIssue.insuranceMemberNumber => l10n.insuranceRequired,
          BookingIssue.familyMember => l10n.errBookingMemberRefused,
          null => l10n.failureMessage(failure),
        };
        switch (issue) {
          case BookingIssue.mode:
            _videoRefused = true;
            _mode = AppointmentMode.inPerson;
          case BookingIssue.insuranceProvider:
            if (insurer != null) _refusedInsurers.add(insurer.id);
            _insurer = null;
            if (draft.doctor.insuranceProviders.every(
              (p) => _refusedInsurers.contains(p.id),
            )) {
              _useInsurance = false;
            }
          case BookingIssue.familyMember:
            _member = null;
          case BookingIssue.insuranceMemberNumber || null:
            break;
        }
      });
      if (issue == BookingIssue.mode ||
          issue == BookingIssue.insuranceProvider) {
        ref.invalidate(doctorProvider(draft.doctor.slug));
      }
      if (issue == BookingIssue.familyMember) {
        ref.invalidate(familyMembersProvider);
      }
      if (failure.code == Failure.network) {
        // The inline message sits at the end of a scrolling body, below the
        // fold on a phone, so a failed request would look like a tap that did
        // nothing. Say it where the patient is looking; the draft is kept.
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.failureMessage(failure))));
      }
      if (failure.code == 'CLINIC_CLOSED') {
        ref.invalidate(doctorSlotsProvider(draft.doctor.slug));
        context.go('/doctors/${draft.doctor.slug}/slots');
        return;
      }
      if (failure.code == 'PATIENT_NAME_REQUIRED') {
        // The account on the server has no name. The reason is already in the
        // bar above the button; the name field this step asks with is what the
        // patient needs, so it appears and the step stays put.
        setState(() => _needsName = _member == null);
        return;
      }
      if (failure.code == 'SLOT_TAKEN' ||
          failure.code == 'SLOT_IN_PAST' ||
          failure.code == 'SLOT_UNAVAILABLE') {
        // The list is stale (the slot went, or its time has passed): reload it and
        // send the patient back to choose again.
        ref.invalidate(doctorSlotsProvider(draft.doctor.slug));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.failureMessage(failure))));
        context.go('/doctors/${draft.doctor.slug}/slots');
      }
      // Everything else keeps the patient on this screen. The reason stays in
      // the bar above the button (see build), next to the retry, instead of
      // living in a snackbar that fades and leaves a button with no reason.
      return;
    }
    final appointment = result.toNullable()!;
    ref.read(lastBookingProvider.notifier).set(appointment);
    // A doctor who hides his own prices leaves this flow without a price, so
    // the confirmation must not print the amount the server still returns.
    final pricesHidden = _price(draft) == null;
    ref.read(lastBookingPricesHiddenProvider.notifier).set(pricesHidden);
    ref.read(selectedCouponProvider.notifier).clear();
    invalidateAppointments(ref);
    ref.invalidate(doctorSlotsProvider(draft.doctor.slug));
    context.go('/booking/success');
    ref.read(bookingDraftProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final draft = ref.watch(bookingDraftProvider);
    if (draft == null) return const Scaffold();
    final isGuest = ref.watch(authControllerProvider).value == null;
    // The booking is for one doctor's clinic, so that clinic answers for the features it decides.
    final features = effectiveFeatures(
      ref,
      ref.watch(bookingDraftProvider)?.doctor.clinic?.id,
    );
    final price = _price(draft);
    final counts = isGuest ? null : ref.watch(bookingCountsProvider);
    final clinicId = draft.doctor.clinic?.id;
    final clinicLimit = counts?.atClinicLimit(clinicId) ?? false;
    final totalLimit = counts?.atTotalLimit ?? false;
    final limited = clinicLimit || totalLimit;
    // A hidden price keeps the discount amount hidden too, so a null counts as
    // nothing to subtract.
    final discount = _coupon != null && _coupon!.valid
        ? (_coupon!.discountEgp ?? 0)
        : 0;
    final slotLocal = ClinicTime.parseTime(
      draft.slot.local,
      onDate: ClinicTime.parseDate(draft.slotDate),
    );
    // Two lines: mixing a date and a time in one RTL run reorders the digits.
    final when =
        '${ClinicTime.date(slotLocal, locale)}\n${ClinicTime.time(slotLocal, locale)}';
    final doctor = draft.doctor;
    final insurers = [
      for (final p in doctor.insuranceProviders)
        if (!_refusedInsurers.contains(p.id)) p,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.confirmTitle),
        bottom: BookingStepHeader(
          height: BookingStepHeader.heightFor(context),
          step: 3,
          doctorName: draft.doctor.name,
          clinicName: draft.doctor.clinic?.name,
          clinicSubtitle: draft.doctor.clinic?.city == null
              ? null
              : placeLabel(context, ref, draft.doctor.clinic!.city!),
        ),
        leading: BackButton(
          key: const Key('confirmBack'),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/doctors/${draft.doctor.slug}/slots');
            }
          },
        ),
      ),
      body: ListView(
        // Leave breathing room above the fixed confirm action so the final
        // controls can always scroll fully into view on short screens.
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
        children: [
          if (limited) ...[
            BookingLimitNotice(clinicLimit: clinicLimit),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SummaryRow(label: l10n.doctorLabel, value: doctor.name),
                  if (doctor.clinic != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 12),
                      child: Row(
                        key: const Key('summaryClinic'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClinicLogo(name: doctor.clinic!.name),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doctor.clinic!.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (doctor.clinic!.address != null)
                                  Text(
                                    doctor.clinic!.address!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  _SummaryRow(
                    label: l10n.whenLabel,
                    value: when,
                    emphasize: true,
                  ),
                ],
              ),
            ),
          ),
          // Only when the booking is for the account holder: a booking for a
          // family member carries that member's name, not his.
          if (_needsName && _member == null) ...[
            const SizedBox(height: 12),
            Card(
              key: const Key('patientNameCard'),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.completeProfileTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.completeProfileSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('patientNameField'),
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 200,
                      buildCounter: (
                        context, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                      decoration: InputDecoration(
                        labelText: l10n.fullNameLabel,
                      ),
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (doctor.services.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l10n.visitType, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final service in doctor.services)
                  ChoiceChip(
                    key: Key('service-${service.id}'),
                    label: Text(service.name),
                    selected: _service?.id == service.id,
                    onSelected: (selected) {
                      setState(() => _service = selected ? service : null);
                      _keepConfirmStep();
                    },
                  ),
              ],
            ),
          ],
          if (features.familyAccounts && !isGuest) ...[
            const SizedBox(height: 20),
            BookingForPicker(
              selected: _member,
              onSelected: (member) {
                setState(() => _member = member);
                _keepVisitDetails();
              },
            ),
          ],
          if (features.videoConsultation &&
              doctor.offersVideo &&
              !_videoRefused) ...[
            const SizedBox(height: 20),
            Text(l10n.visitModeLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<AppointmentMode>(
              key: const Key('visitMode'),
              segments: [
                ButtonSegment(
                  value: AppointmentMode.inPerson,
                  icon: const Icon(Icons.local_hospital_outlined),
                  label: Text(l10n.inPerson),
                ),
                ButtonSegment(
                  value: AppointmentMode.video,
                  icon: const Icon(Icons.videocam_outlined),
                  label: Text(l10n.videoVisit),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) {
                setState(() => _mode = s.first);
                _keepVisitDetails();
              },
            ),
            if (_mode == AppointmentMode.video)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 6),
                child: Text(
                  l10n.videoConfirmNote,
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
          if (features.insurance && insurers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              key: _insuranceCardKey,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      key: const Key('useInsurance'),
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.health_and_safety_outlined),
                      title: Text(l10n.useInsurance),
                      value: _useInsurance,
                      onChanged: (value) {
                        setState(() {
                          _useInsurance = value;
                          _insuranceError = false;
                        });
                        _keepVisitDetails();
                      },
                    ),
                    if (_useInsurance) ...[
                      DropdownButtonFormField<InsuranceProvider>(
                        key: const Key('insurerField'),
                        initialValue: _insurer,
                        decoration: InputDecoration(
                          labelText: l10n.insuranceProviderLabel,
                        ),
                        items: [
                          for (final provider in insurers)
                            DropdownMenuItem(
                              value: provider,
                              child: Text(provider.name),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _insurer = value;
                            if (value != null) _insuranceError = false;
                          });
                          _keepVisitDetails();
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('memberNumberField'),
                        controller: _memberNumber,
                        maxLength: 100,
                        buildCounter: localizedFieldCounter,
                        inputFormatters: [noLeadingSpace],
                        textDirection: TextDirection.ltr,
                        onChanged: (_) {
                          if (_insuranceError) {
                            setState(() => _insuranceError = false);
                          }
                          _keepVisitDetails();
                        },
                        decoration: InputDecoration(
                          labelText: l10n.insuranceMemberLabel,
                        ),
                      ),
                    ],
                    if (_insuranceError) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.insuranceRequired,
                        key: const Key('insuranceError'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (features.referralSource) ...[
            const SizedBox(height: 20),
            Text(l10n.referralTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              l10n.referralHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in ReferralSource.values)
                  ChoiceChip(
                    key: Key('referral-${option.code}'),
                    label: Text(option.label(l10n)),
                    selected: _referral == option.code,
                    onSelected: (selected) {
                      setState(() => _referral = selected ? option.code : null);
                      _keepConfirmStep();
                    },
                  ),
              ],
            ),
          ],
          if (features.promotions) ...[
            const SizedBox(height: 20),
            CouponField(
              doctorId: doctor.id,
              serviceId: _service?.id,
              initialCode: _initialCoupon,
              initialTypedCode: draft.couponCode,
              canValidate: !isGuest,
              onNeedsSignIn: () => context.push(
                Uri(
                  path: '/login',
                  queryParameters: {'from': '/booking/confirm'},
                ).toString(),
              ),
              onChanged: (code, validation) {
                setState(() {
                  _couponCode = code;
                  _coupon = validation;
                });
                _keepConfirmStep();
              },
            ),
          ],
          if ((features.promotions || features.onlinePayments) &&
              price != null) ...[
            const SizedBox(height: 12),
            _PriceSummary(price: price, discount: discount),
          ],
          const SizedBox(height: 20),
          TextField(
            key: const Key('noteField'),
            controller: _note,
            maxLines: 3,
            maxLength: 500,
            buildCounter: localizedFieldCounter,
            onChanged: (_) => _keepConfirmStep(),
            decoration: InputDecoration(labelText: l10n.noteLabel),
          ),
          const SizedBox(height: 8),
          Card(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text(
                features.onlinePayments
                    ? l10n.payOnlineOrClinic
                    : l10n.payAtClinic,
              ),
              subtitle: features.onlinePayments
                  ? null
                  : Text(l10n.payAtClinicDetail),
            ),
          ),
          const SizedBox(height: 12),
          const PendingConfirmationNotice(),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const Key('bookingError'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null && !_booking)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: _FailureBanner(
                    key: const Key('bookingFailureBanner'),
                    message: _error!,
                    onRetry: _confirm,
                  ),
                ),
              if (isGuest)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: Text(
                    l10n.signInToBookHint,
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              FilledButton(
                key: const Key('confirmBooking'),
                onPressed: (_booking || limited)
                    ? null
                    : isGuest
                    ? () => context.push(
                        Uri(
                          path: '/login',
                          queryParameters: {'from': '/booking/confirm'},
                        ).toString(),
                      )
                    : _confirm,
                child: _booking
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        // With manualReview off the booking is confirmed at
                        // once, so the button confirms it; with it on the
                        // booking is a request the clinic answers.
                        isGuest
                            ? l10n.signInToBook
                            : features.manualReview
                            ? l10n.sendBookingRequest
                            : l10n.confirmBooking,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: emphasize
                ? theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  )
                : theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

/// Price, discount and total of the visit being booked.
class _PriceSummary extends StatelessWidget {
  const _PriceSummary({required this.price, required this.discount});

  final num price;
  final num discount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final total = (price - discount).clamp(0, price);
    Widget row(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
    return Card(
      key: const Key('priceSummary'),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(14),
        child: Column(
          children: [
            row(l10n.priceLabel, l10n.priceEgp(price)),
            if (discount > 0)
              row(
                l10n.discountLabel,
                l10n.priceEgp(discount),
                style: const TextStyle(color: AppColors.success),
              ),
            const Divider(height: 16),
            row(
              l10n.totalLabel,
              l10n.priceEgp(total),
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Why the last attempt was refused, kept above the button with the retry, so
/// the reason cannot scroll away or fade while the button stays dead.
class _FailureBanner extends StatelessWidget {
  const _FailureBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              key: const Key('bookingFailureReason'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            key: const Key('bookingFailureRetry'),
            onPressed: onRetry,
            child: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}
