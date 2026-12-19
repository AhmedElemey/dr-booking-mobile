import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/records/domain/record_attachment.dart';

void main() {
  group('record attachment target', () {
    test('an x-ray is an image and a voice note is a recording', () {
      expect(
        attachmentTargetFor(contentType: 'image/jpeg', fileName: 'x-ray.jpg'),
        AttachmentTarget.image,
      );
      expect(
        attachmentTargetFor(contentType: 'audio/mp4', fileName: 'note.m4a'),
        AttachmentTarget.audio,
      );
    });

    test('a type that carries a charset is still its type', () {
      expect(
        attachmentTargetFor(
          contentType: 'image/png; charset=binary',
          fileName: 'x.png',
        ),
        AttachmentTarget.image,
      );
    });

    test('without a type the name decides', () {
      expect(
        attachmentTargetFor(contentType: '', fileName: 'panorama.PNG'),
        AttachmentTarget.image,
      );
      expect(
        attachmentTargetFor(contentType: '', fileName: 'note.mp3'),
        AttachmentTarget.audio,
      );
      expect(
        attachmentTargetFor(contentType: '', fileName: 'report.pdf'),
        AttachmentTarget.pdf,
      );
    });

    test('anything else is handed on as a file', () {
      final attachment = RecordAttachment(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'scan.dcm',
        contentType: 'application/dicom',
      );

      expect(attachment.target, AttachmentTarget.file);
    });
  });
}
