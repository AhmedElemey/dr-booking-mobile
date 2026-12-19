import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/records/domain/patient_records.dart';

// Ahmed, Dec 19, 2026: the patient sees his X-ray and his voice note in the app. The API sends seven kinds now; the app
// has to name every one of them instead of falling back to "note", or an X-ray reads as a note on his own record.
void main() {
  group('record kinds', () {
    test('reads every kind the API sends', () {
      expect(RecordKind.parse('Note'), RecordKind.note);
      expect(RecordKind.parse('Diagnosis'), RecordKind.diagnosis);
      expect(RecordKind.parse('Prescription'), RecordKind.prescription);
      expect(RecordKind.parse('Attachment'), RecordKind.attachment);
      expect(RecordKind.parse('Consent'), RecordKind.consent);
      expect(RecordKind.parse('Xray'), RecordKind.xray);
      expect(RecordKind.parse('VoiceNote'), RecordKind.voiceNote);
    });

    test('falls back to a note for anything it does not know', () {
      expect(RecordKind.parse(null), RecordKind.note);
      expect(RecordKind.parse('SomethingNew'), RecordKind.note);
    });

    test('an X-ray and a voice note arrive with their file attached', () {
      Map<String, dynamic> entry(String kind) => {
        'id': 'e1',
        'kind': kind,
        'title': 't',
        'attachmentUrl': 'https://x/uploads/a',
        'createdAt': '2026-10-01T10:00:00Z',
      };

      final xray = RecordEntry.fromJson(entry('Xray'));
      expect(xray.kind, RecordKind.xray);
      expect(xray.hasAttachment, isTrue);

      final voiceNote = RecordEntry.fromJson(entry('VoiceNote'));
      expect(voiceNote.kind, RecordKind.voiceNote);
      expect(voiceNote.hasAttachment, isTrue);
    });
  });
}
