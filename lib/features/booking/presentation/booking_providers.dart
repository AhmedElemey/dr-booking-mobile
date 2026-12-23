import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/domain/clinic.dart';
import '../../appointments/domain/appointment.dart';
import '../domain/booking_draft.dart';

class BookingDraftController extends Notifier<BookingDraft?> {
  @override
  BookingDraft? build() => null;

  void set(BookingDraft draft) => state = draft;

  /// Keeps what the patient picked on the confirm step in the draft, so a guest
  /// who signs in there finds his note, visit type and referral answer again
  /// when the router rebuilds the step on the way back.
  void keepConfirmStep({
    required ServiceItem? service,
    required String note,
    required String? referralSource,
  }) {
    final draft = state;
    if (draft == null) return;
    state = draft.withConfirmStep(
      service: service,
      note: note,
      referralSource: referralSource,
    );
  }

  void clear() => state = null;
}

final bookingDraftProvider =
    NotifierProvider<BookingDraftController, BookingDraft?>(
      BookingDraftController.new,
    );

class LastBookingController extends Notifier<Appointment?> {
  @override
  Appointment? build() => null;

  void set(Appointment appointment) => state = appointment;
}

/// The appointment just booked, shown on the success screen (local state).
final lastBookingProvider =
    NotifierProvider<LastBookingController, Appointment?>(
      LastBookingController.new,
    );

class LastBookingPricesHiddenController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool hidden) => state = hidden;
}

/// Whether the doctor whose booking was just made hides his own prices. The
/// appointment the API returns still carries the amounts, so the confirmation
/// asks this instead of printing a price the doctor chose not to publish.
final lastBookingPricesHiddenProvider =
    NotifierProvider<LastBookingPricesHiddenController, bool>(
      LastBookingPricesHiddenController.new,
    );
