import '../../doctor/domain/doctor.dart';
import 'specialty.dart';

/// One row under the home search box: a doctor the server matched on the typed text, or a
/// specialty of the platform whose name contains it. Both come from the API, so nothing here is a
/// list the app keeps by itself.
class SearchSuggestion {
  const SearchSuggestion.doctor(Doctor this.doctor) : specialty = null;

  const SearchSuggestion.specialty(Specialty this.specialty) : doctor = null;

  final Doctor? doctor;
  final Specialty? specialty;
}
