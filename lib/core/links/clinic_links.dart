/// Where a clinic's Directions action points: a Google Maps search for the
/// clinic's name and address. The clinic page and the doctor page both use
/// this, so a tap on either opens the same place.
Uri clinicDirectionsUri({required String name, String? address}) =>
    Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': [name, ?address].join(', '),
    });
