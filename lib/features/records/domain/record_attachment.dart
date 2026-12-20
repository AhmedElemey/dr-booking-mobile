import 'dart:typed_data';

/// One attachment the patient opened: the bytes, the name the server gave it
/// and its type. It stays bytes on both platforms, because the browser has no
/// file system to write to and the phone writes a temp file only at the moment
/// it hands the file to the system viewer (Ahmed, Dec 20, 2026).
class RecordAttachment {
  const RecordAttachment({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;

  /// How the viewer shows it: an image or a recording opens and plays where it
  /// is, anything else is handed on as a file.
  AttachmentTarget get target =>
      attachmentTargetFor(contentType: contentType, fileName: fileName);
}

/// What opening an attachment does with it.
enum AttachmentTarget { image, audio, pdf, file }

/// The target for one attachment, from its type and, when the server sent no
/// type, from the name the server gave it.
AttachmentTarget attachmentTargetFor({
  required String contentType,
  required String fileName,
}) {
  final type = contentType.split(';').first.trim().toLowerCase();
  final name = fileName.toLowerCase();
  if (type.startsWith('image/') || (type.isEmpty && _isImageName(name))) {
    return AttachmentTarget.image;
  }
  if (type.startsWith('audio/') || (type.isEmpty && _isAudioName(name))) {
    return AttachmentTarget.audio;
  }
  if (type == 'application/pdf' || (type.isEmpty && name.endsWith('.pdf'))) {
    return AttachmentTarget.pdf;
  }
  return AttachmentTarget.file;
}

bool _isImageName(String name) =>
    const ['.jpg', '.jpeg', '.png', '.webp', '.gif'].any(name.endsWith);

bool _isAudioName(String name) =>
    const ['.m4a', '.mp3', '.aac', '.wav', '.ogg', '.opus'].any(name.endsWith);

/// Opens one attachment the way its platform can; true when it was taken.
typedef AttachmentOpener = Future<bool> Function(RecordAttachment attachment);
