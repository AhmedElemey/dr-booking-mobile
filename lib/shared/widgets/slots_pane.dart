import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/display_labels.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/network/failure.dart';
import '../../features/doctor/domain/doctor_slots.dart';
import '../../features/doctor/presentation/doctor_providers.dart';
import 'error_view.dart';
import 'slot_picker.dart';

/// Loads a doctor's open slots and shows the picker (shared by booking and
/// reschedule). [onLoaded] receives the response so the host screen can read the
/// timezone and day of the chosen slot.
class SlotsPane extends ConsumerWidget {
  const SlotsPane({
    super.key,
    required this.doctorKey,
    required this.selected,
    required this.onSelected,
    this.emptyAction,
    this.footer,
    this.initialDate,
  });

  final String doctorKey;
  final Slot? selected;
  final void Function(Slot slot, DoctorSlots slots) onSelected;

  /// Shown under the "no times" message (for example "Join the waiting list").
  final Widget? emptyAction;

  /// Shown under the slot picker.
  final Widget? footer;

  /// The day to open on when nothing is selected yet, as the API's `date`.
  final String? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final slotsAsync = ref.watch(doctorSlotsProvider(doctorKey));
    return slotsAsync.when(
      // A reload must not blank the pane back to a spinner. After a failure
      // Riverpod retries on its own (10 times, 200 ms to 6.4 s apart) and every
      // retry arrives as a loading state that still carries the failure, so the
      // default would hide the message and the retry button for ~38 seconds
      // while the screen looked like it was still loading. The failure stays on
      // screen until a fetch actually succeeds, and "Try again" works too.
      skipLoadingOnReload: true,
      loading: () => const LoadingView(),
      error: (error, _) => error is Failure && error.code == 'NOT_FOUND'
          // A doctor id that does not exist is not a fetch that went wrong:
          // there is nothing to retry, so the pane says which doctor is missing
          // instead of offering a button that can only fail again.
          ? EmptyView(
              key: const Key('slotsDoctorNotFound'),
              message: l10n.doctorNotFound,
              icon: Icons.person_off_outlined,
            )
          : ErrorView(
              key: const Key('slotsError'),
              error: error,
              title: l10n.errLoadSlots,
              onRetry: () => ref.invalidate(doctorSlotsProvider(doctorKey)),
            ),
      data: (slots) {
        if (slots.isEmpty && slots.closedDates.isEmpty) {
          return EmptyView(
            message: l10n.noAvailability,
            icon: Icons.event_busy_outlined,
            action: emptyAction,
          );
        }
        return Column(
          children: [
            Expanded(
              child: SlotPicker(
                slots: slots,
                selected: selected,
                initialDate: initialDate,
                onSelected: (slot) => onSelected(slot, slots),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.clinicTimeNote(timezoneLabel(slots.timezone, l10n)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            ?footer,
          ],
        );
      },
    );
  }
}
