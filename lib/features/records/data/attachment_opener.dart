/// Opens a record attachment the way the platform under it can: the phone
/// writes a temp file and hands it to the system viewer, the browser gets a URL
/// it can show, because it has neither a file system nor a viewer to call
/// (Ahmed, Dec 20, 2026).
library;

export 'attachment_opener_io.dart'
    if (dart.library.js_interop) 'attachment_opener_web.dart';
