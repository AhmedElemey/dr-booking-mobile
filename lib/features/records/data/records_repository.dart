import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';

import '../domain/patient_records.dart';
import '../domain/record_attachment.dart';

import 'attachment_opener.dart';

class RecordsRepository {
  RecordsRepository(this._dio);

  final Dio _dio;

  /// The signed-in patient's records, or a family member's.
  ApiResult<PatientRecords> mine({String? familyMemberId}) =>
      guardApi(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/me/records',
          queryParameters: {'familyMemberId': ?familyMemberId},
        );
        return PatientRecords.fromJson(response.data!);
      });

  /// Downloads a record's attachment with the authenticated client (the
  /// endpoint needs the bearer token) and hands back its bytes, its name and
  /// its type. The file itself is the platform's business: the browser has
  /// nothing to write to (Ahmed, Dec 20, 2026).
  ApiResult<RecordAttachment> downloadAttachment(String recordId) =>
      guardApi(() async {
        final response = await _dio.get<List<int>>(
          '/me/records/${Uri.encodeComponent(recordId)}/attachment',
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = response.data;
        if (bytes == null || bytes.isEmpty) {
          throw const Failure(code: 'NOT_FOUND');
        }
        final contentType = response.headers.value('content-type') ?? '';
        return RecordAttachment(
          bytes: Uint8List.fromList(bytes),
          fileName: attachmentFileName(
            contentDisposition: response.headers.value('content-disposition'),
            contentType: contentType,
          ),
          contentType: contentType,
        );
      });
}

const _extensions = {
  'application/pdf': 'pdf',
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'image/gif': 'gif',
  'text/plain': 'txt',
};

String _safeName(String raw, String fallback) {
  final base = raw.split(RegExp(r'[\\/]')).last;
  final clean = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return clean.isEmpty || clean.replaceAll('.', '').isEmpty ? fallback : clean;
}

/// A safe local file name for a download: the server's `filename` when there is
/// one (path parts and odd characters removed), else `attachment.<ext>` from the
/// content type, so the system viewer can tell what kind of file it is.
String attachmentFileName({String? contentDisposition, String? contentType}) {
  final match = RegExp(
    r'''filename\*?=(?:UTF-8'')?"?([^";]+)"?''',
    caseSensitive: false,
  ).firstMatch(contentDisposition ?? '');
  if (match != null) {
    final decoded = Uri.decodeComponent(match.group(1)!.trim());
    final safe = _safeName(decoded, '');
    if (safe.isNotEmpty) return safe;
  }
  final type = (contentType ?? '').split(';').first.trim().toLowerCase();
  final extension = _extensions[type];
  return extension == null ? 'attachment' : 'attachment.$extension';
}

/// Opens a downloaded attachment the way this platform can; false when it
/// could not be opened. The phone hands a temp file to the system viewer, the
/// browser shows a blob URL (Ahmed, Dec 20, 2026).
final attachmentOpenerProvider = Provider<AttachmentOpener>(
  (ref) => createAttachmentOpener(),
);

final recordsRepositoryProvider = Provider<RecordsRepository>(
  (ref) => RecordsRepository(ref.watch(dioProvider)),
);
