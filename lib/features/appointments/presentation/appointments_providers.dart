import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../data/appointments_repository.dart';
import '../domain/appointment.dart';

/// Bumped when the app comes back to the foreground. A list or detail that is
/// on screen re-reads then, instead of showing a visit the clinic has already
/// cancelled or moved.
class AppointmentsRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final appointmentsRevisionProvider =
    NotifierProvider<AppointmentsRevision, int>(AppointmentsRevision.new);

class AppointmentListNotifier extends PagedNotifier<Appointment> {
  AppointmentListNotifier(this.scope);

  final AppointmentScope scope;

  @override
  void watchInputs() {
    ref.watch(localeProvider);
    ref.watch(appointmentsRevisionProvider);
  }

  @override
  ApiResult<Paged<Appointment>> fetchPage(int page) =>
      ref.read(appointmentsRepositoryProvider).list(scope, page: page);
}

final appointmentListProvider = AsyncNotifierProvider.autoDispose
    .family<AppointmentListNotifier, PagedState<Appointment>, AppointmentScope>(
      AppointmentListNotifier.new,
    );

final appointmentProvider = FutureProvider.autoDispose
    .family<Appointment, String>((ref, id) {
      ref.watch(localeProvider);
      ref.watch(appointmentsRevisionProvider);
      return ref.watch(appointmentsRepositoryProvider).get(id).unwrap();
    });

/// Drop cached lists/details after a booking, cancel or reschedule.
void invalidateAppointments(WidgetRef ref, {String? id}) {
  ref.invalidate(appointmentListProvider);
  if (id != null) ref.invalidate(appointmentProvider(id));
}
