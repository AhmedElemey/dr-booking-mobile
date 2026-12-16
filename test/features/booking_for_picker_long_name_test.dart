import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/family/domain/family_member.dart';
import 'package:moonlight/features/family/presentation/booking_for_picker.dart';
import 'package:moonlight/features/family/presentation/family_providers.dart';

void main() {
  testWidgets('a long family name ellipsizes instead of clipping mid-word', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    const longName =
        'محمد أحمد عبد الرحمن السيد إبراهيم مصطفى حسين عبد الله محمود';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          familyMembersProvider.overrideWith(
            (ref) async => const [
              FamilyMember(
                id: 'm1',
                fullName: longName,
                relation: FamilyRelation.child,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BookingForPicker(selected: null, onSelected: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chip = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').contains(longName),
      ),
    );
    expect(chip.maxLines, 1);
    expect(chip.overflow, TextOverflow.ellipsis);
  });
}
