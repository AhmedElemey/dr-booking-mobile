import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/record_attachment.dart';

/// The phone's opener: the bytes go into a temp file under the app's own
/// folder and the system viewer opens it. Android is untouched by the web fix.
AttachmentOpener createAttachmentOpener({
  Future<Directory> Function()? tempDir,
}) {
  final root = tempDir ?? getTemporaryDirectory;
  return (attachment) async {
    final folder = Directory('${(await root()).path}/attachments');
    await folder.create(recursive: true);
    final file = File('${folder.path}/${attachment.fileName}');
    await file.writeAsBytes(attachment.bytes, flush: true);
    final result = await OpenFilex.open(file.path);
    return result.type == ResultType.done;
  };
}
