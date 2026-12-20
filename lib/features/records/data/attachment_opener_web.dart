import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../domain/record_attachment.dart';

/// The browser's opener: no file system and no viewer to call, so the bytes
/// become a blob URL. An image or a recording opens in a tab of its own and the
/// browser plays it there; anything else downloads under the name the server
/// gave it, which is what the website does with the same file
/// (Ahmed, Dec 20, 2026).
AttachmentOpener createAttachmentOpener() => (attachment) async {
  final type = attachment.contentType.isEmpty
      ? 'application/octet-stream'
      : attachment.contentType;
  final blob = web.Blob(
    [attachment.bytes.toJS].toJS,
    web.BlobPropertyBag(type: type),
  );
  final url = web.URL.createObjectURL(blob);
  if (attachment.target == AttachmentTarget.file) {
    // A download is not a new tab, so the browser never blocks it and the name
    // the server gave the file is kept.
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = attachment.fileName;
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
  } else if (web.window.open(url, '_blank') == null) {
    // The bytes were fetched first, so the browser may treat the tab as a popup
    // and refuse it. Then the file opens in the tab the patient is already in,
    // rather than nothing happening at all (Ahmed, Dec 20, 2026).
    web.window.location.href = url;
  }
  // Released once the tab has the bytes: revoking straight away cancels a
  // download in some browsers.
  Future<void>.delayed(
    const Duration(minutes: 1),
    () => web.URL.revokeObjectURL(url),
  );
  return true;
};
