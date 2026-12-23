import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import '../utils/api_error_message.dart';

/// Direct-to-Cloudinary upload using a signed payload from back_saas.
class CloudinaryUpload {
  static const _imageTimeout = Duration(minutes: 2);
  static const _chunkTimeout = Duration(minutes: 2);
  static const _lastChunkTimeout = Duration(minutes: 8);
  /// Cloudinary requires files over 100 MB to be chunked; 6 MB matches their examples.
  static const _chunkSize = 6 * 1024 * 1024;

  static Future<String> uploadImage({
    required String filePath,
    String folder = 'misc',
  }) async {
    final result = await _uploadFile(
      filePath: filePath,
      folder: folder,
      resourceType: 'image',
      fallbackError: 'Зураг байршуулахад алдаа гарлаа',
    );
    return result.url;
  }

  /// Uploads a video to Cloudinary (`video/upload`) in 6 MB chunks so large
  /// iPhone recordings do not hang a single multipart request.
  static Future<CloudinaryVideoUpload> uploadVideo({
    required String filePath,
    String folder = 'equipment',
    void Function(double progress)? onProgress,
  }) async {
    final sig = await _signature(folder);
    final result = await _uploadVideoChunked(
      filePath: filePath,
      sig: sig,
      onProgress: onProgress,
    );
    return CloudinaryVideoUpload(
      url: result.url,
      durationSeconds: result.durationSeconds,
    );
  }

  static Future<_CloudinaryUploadResult> _uploadFile({
    required String filePath,
    required String folder,
    required String resourceType,
    required String fallbackError,
  }) async {
    final sig = await _signature(folder);

    final file = File(filePath);
    final filename = _safeFilename(file);

    final uploadRequest = http.MultipartRequest(
      'POST',
      Uri.parse(
        'https://api.cloudinary.com/v1_1/${sig['cloudName']}/$resourceType/upload',
      ),
    );
    _applySignature(uploadRequest, sig);
    uploadRequest.files.add(
      await http.MultipartFile.fromPath('file', filePath, filename: filename),
    );

    final client = http.Client();
    try {
      final uploadResponse = await client
          .send(uploadRequest)
          .timeout(_imageTimeout);
      return _parseUploadResponse(
        uploadResponse,
        await uploadResponse.stream.bytesToString().timeout(
          const Duration(seconds: 30),
        ),
        fallbackError,
      );
    } on TimeoutException {
      throw ApiException('Файл байршуулах хугацаа хэтэрлээ. Дахин оролдоно уу');
    } finally {
      client.close();
    }
  }

  static Future<_CloudinaryUploadResult> _uploadVideoChunked({
    required String filePath,
    required Map<String, dynamic> sig,
    void Function(double progress)? onProgress,
  }) async {
    final file = File(filePath);
    final fileLength = await file.length();
    if (fileLength <= 0) {
      throw ApiException('Бичлэг хоосон байна');
    }
    final filename = _safeFilename(file);
    final uniqueId =
        '${DateTime.now().millisecondsSinceEpoch}-$fileLength';
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${sig['cloudName']}/video/upload',
    );

    final client = http.Client();
    try {
      onProgress?.call(0);
      Map<String, dynamic>? lastJson;
      var start = 0;
      while (start < fileLength) {
        final endExclusive = min(start + _chunkSize, fileLength);
        final isLast = endExclusive >= fileLength;
        final chunk = await _readChunk(filePath, start, endExclusive - start);

        final request = http.MultipartRequest('POST', uri);
        _applySignature(request, sig);
        request.headers['X-Unique-Upload-Id'] = uniqueId;
        request.headers['Content-Range'] =
            'bytes $start-${endExclusive - 1}/$fileLength';
        request.files.add(
          http.MultipartFile.fromBytes('file', chunk, filename: filename),
        );

        final response = await client.send(request).timeout(
          isLast ? _lastChunkTimeout : _chunkTimeout,
        );
        final body = await response.stream.bytesToString().timeout(
          const Duration(seconds: 30),
        );
        final decoded = body.isEmpty ? null : jsonDecode(body);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          final error = decoded is Map ? decoded['error'] : null;
          final message = error is Map ? error['message']?.toString() : null;
          throw ApiException(
            sanitizeApiMessage(
              message,
              fallback: 'Бичлэг байршуулахад алдаа гарлаа',
              statusCode: response.statusCode,
            ),
            status: response.statusCode,
          );
        }
        if (decoded is Map<String, dynamic>) {
          lastJson = decoded;
        } else if (decoded is Map) {
          lastJson = Map<String, dynamic>.from(decoded);
        }

        start = endExclusive;
        onProgress?.call((start / fileLength).clamp(0, 1));
      }

      if (lastJson == null || lastJson['secure_url'] == null) {
        throw ApiException('Бичлэг байршуулахад алдаа гарлаа');
      }
      final durationRaw = lastJson['duration'];
      return _CloudinaryUploadResult(
        url: lastJson['secure_url'].toString(),
        durationSeconds: durationRaw is num ? durationRaw.toDouble() : null,
      );
    } on TimeoutException {
      throw ApiException(
        'Бичлэг байршуулах хугацаа хэтэрлээ. Дахин оролдоно уу',
      );
    } finally {
      client.close();
    }
  }

  static Future<Uint8List> _readChunk(
    String path,
    int start,
    int length,
  ) {
    return Isolate.run(() {
      final raf = File(path).openSync();
      try {
        raf.setPositionSync(start);
        return raf.readSync(length);
      } finally {
        raf.closeSync();
      }
    });
  }

  static void _applySignature(
    http.MultipartRequest request,
    Map<String, dynamic> sig,
  ) {
    request.fields['api_key'] = sig['apiKey'].toString();
    request.fields['timestamp'] = sig['timestamp'].toString();
    request.fields['signature'] = sig['signature'].toString();
    request.fields['folder'] = sig['folder'].toString();
  }

  static String _safeFilename(File file) {
    final raw = file.uri.pathSegments.isEmpty
        ? 'video.mp4'
        : file.uri.pathSegments.last;
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? 'video.mp4' : cleaned;
  }

  static _CloudinaryUploadResult _parseUploadResponse(
    http.StreamedResponse uploadResponse,
    String uploadBody,
    String fallbackError,
  ) {
    final uploadJson = jsonDecode(uploadBody);
    if (uploadJson is! Map ||
        uploadResponse.statusCode < 200 ||
        uploadResponse.statusCode >= 300 ||
        uploadJson['secure_url'] == null) {
      final error = uploadJson is Map ? uploadJson['error'] : null;
      final message = error is Map ? error['message']?.toString() : null;
      throw ApiException(
        sanitizeApiMessage(
          message,
          fallback: fallbackError,
          statusCode: uploadResponse.statusCode,
        ),
        status: uploadResponse.statusCode,
      );
    }
    final durationRaw = uploadJson['duration'];
    return _CloudinaryUploadResult(
      url: uploadJson['secure_url'].toString(),
      durationSeconds: durationRaw is num ? durationRaw.toDouble() : null,
    );
  }

  static Future<Map<String, dynamic>> _signature(String folder) async {
    final signatureResponse = await ApiClient.post(
      '/api/v1/uploads/image-signature',
      body: {'folder': folder},
    );
    final signatureDecoded = jsonDecode(
      signatureResponse.body.isNotEmpty ? signatureResponse.body : '{}',
    );
    if (signatureResponse.statusCode < 200 ||
        signatureResponse.statusCode >= 300) {
      final message = signatureDecoded is Map
          ? signatureDecoded['message']?.toString()
          : null;
      throw ApiException(
        sanitizeApiMessage(
          message,
          fallback: 'Файл байршуулах боломжгүй байна',
          statusCode: signatureResponse.statusCode,
        ),
        status: signatureResponse.statusCode,
      );
    }
    if (signatureDecoded is! Map) {
      throw ApiException('Upload signature буруу байна');
    }
    return unwrapApiPayload(Map<String, dynamic>.from(signatureDecoded));
  }
}

class CloudinaryVideoUpload {
  final String url;
  final double? durationSeconds;

  const CloudinaryVideoUpload({required this.url, this.durationSeconds});
}

class _CloudinaryUploadResult {
  final String url;
  final double? durationSeconds;

  const _CloudinaryUploadResult({required this.url, this.durationSeconds});
}
