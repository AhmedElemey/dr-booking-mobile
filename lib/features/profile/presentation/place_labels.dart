import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/display_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../data/places_repository.dart';
import '../domain/place.dart';

/// The name of a governorate or a city in the patient's language.
///
/// The platform's place list is the source, so a town the console adds reads right in the app
/// without a release; the names the app shipped with are only the fallback for a value the list
/// does not know or has not loaded yet.
String placeLabel(BuildContext context, WidgetRef ref, String value) {
  final english = Localizations.localeOf(context).languageCode == 'en';
  final names = PlaceNames.from(ref.watch(placesProvider).value ?? const []);
  return names.label(value, english: english) ??
      cityLabel(value, AppLocalizations.of(context));
}
