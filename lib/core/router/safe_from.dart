/// Accepts only an in-app path as a post-login (or post-language) destination,
/// so a link cannot send the app to another origin.
String? safeFrom(String? from) =>
    from != null && from.startsWith('/') && !from.startsWith('//')
    ? from
    : null;
