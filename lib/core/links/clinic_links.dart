import '../config/brand.g.dart';

/// Whether the deployment has a real website domain yet. The template ships
/// `drbooking.example`, and the reserved `.example`/`.test`/`.invalid` domains
/// resolve to nothing: a link built on one is a dead link.
bool hasRealWebsiteDomain({String domain = Brand.websiteDomain}) {
  final value = domain.trim().toLowerCase();
  if (value.isEmpty) return false;
  return !value.endsWith('.example') &&
      !value.endsWith('.test') &&
      !value.endsWith('.invalid');
}

/// The website's privacy page in the reader's language, or null while the
/// domain is still the template's placeholder: the consent line then keeps its
/// sentence and drops the link instead of pointing at a page that does not
/// exist.
Uri? privacyPageUri({
  required String languageCode,
  String domain = Brand.websiteDomain,
}) {
  if (!hasRealWebsiteDomain(domain: domain)) return null;
  return Uri.https(domain, '/${languageCode == 'en' ? 'en' : 'ar'}/privacy');
}

/// Where a clinic's Directions action points: a Google Maps search for the
/// clinic's name and address. The clinic page and the doctor page both use
/// this, so a tap on either opens the same place.
Uri clinicDirectionsUri({required String name, String? address}) =>
    Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': [name, ?address].join(', '),
    });
