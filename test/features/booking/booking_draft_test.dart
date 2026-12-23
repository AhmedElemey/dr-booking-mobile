import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/booking/domain/booking_draft.dart';
import 'package:moonlight/features/booking/presentation/booking_providers.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/domain/doctor_slots.dart';
import 'package:moonlight/features/family/domain/family_member.dart';
import 'package:moonlight/features/insurance/domain/insurance.dart';

BookingDraft _draft() => BookingDraft(
  doctor: const Doctor(
    id: 'doc-1',
    slug: 'mona-hassan',
    name: 'Dr. Mona Hassan',
  ),
  slot: Slot(
    id: 'slot-1',
    startsAt: DateTime.utc(2026, 12, 24, 10),
    endsAt: DateTime.utc(2026, 12, 24, 10, 30),
    local: '12:00',
  ),
  timezone: 'Africa/Cairo',
  slotDate: '2026-12-24',
);

const _insurer = InsuranceProvider(id: 'ins-axa', name: 'AXA');
const _member = FamilyMember(
  id: 'fam-1',
  fullName: 'Youssef',
  relation: FamilyRelation.child,
);

void main() {
  test('replacing the visit details keeps the rest of the draft', () {
    final draft = _draft();
    final updated = draft.withVisitDetails(
      mode: AppointmentMode.video,
      useInsurance: false,
      insurer: null,
      insuranceMemberNumber: '',
      familyMember: null,
    );

    expect(updated.doctor, same(draft.doctor));
    expect(updated.slot, same(draft.slot));
    expect(updated.timezone, draft.timezone);
    expect(updated.slotDate, draft.slotDate);
    expect(updated.mode, AppointmentMode.video);
  });

  test('one visit detail never wipes the others', () {
    final draft = _draft();
    final withMode = draft.withVisitDetails(
      mode: AppointmentMode.video,
      useInsurance: false,
      insurer: null,
      insuranceMemberNumber: '',
      familyMember: null,
    );
    final withInsurance = withMode.withVisitDetails(
      mode: withMode.mode,
      useInsurance: true,
      insurer: _insurer,
      insuranceMemberNumber: 'M-1',
      familyMember: withMode.familyMember,
    );
    final withMember = withInsurance.withVisitDetails(
      mode: withInsurance.mode,
      useInsurance: withInsurance.useInsurance,
      insurer: withInsurance.insurer,
      insuranceMemberNumber: withInsurance.insuranceMemberNumber,
      familyMember: _member,
    );

    expect(withInsurance.mode, AppointmentMode.video);
    expect(withMember.mode, AppointmentMode.video);
    expect(withMember.useInsurance, isTrue);
    expect(withMember.insurer, _insurer);
    expect(withMember.insuranceMemberNumber, 'M-1');
    expect(withMember.familyMember, _member);
  });

  test('the controller writes them on the draft and clear takes them', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(bookingDraftProvider.notifier);

    // No draft yet: nothing to write to, and no crash.
    controller.keepVisitDetails(
      mode: AppointmentMode.video,
      useInsurance: true,
      insurer: _insurer,
      insuranceMemberNumber: 'M-1',
      familyMember: _member,
    );
    expect(container.read(bookingDraftProvider), isNull);

    controller.set(_draft());
    controller.keepVisitDetails(
      mode: AppointmentMode.video,
      useInsurance: true,
      insurer: _insurer,
      insuranceMemberNumber: 'M-1',
      familyMember: _member,
    );
    final kept = container.read(bookingDraftProvider)!;
    expect(kept.mode, AppointmentMode.video);
    expect(kept.useInsurance, isTrue);
    expect(kept.insurer, _insurer);
    expect(kept.insuranceMemberNumber, 'M-1');
    expect(kept.familyMember, _member);
    expect(kept.doctor.id, 'doc-1');

    controller.clear();
    expect(container.read(bookingDraftProvider), isNull);
  });
}
