import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryException implements Exception {
  final String message;
  const CloudinaryException(this.message);

  @override
  String toString() => message;
}

class CloudinaryService {
  CloudinaryService({http.Client? client}) : _client = client;

  static const String cloudName = 'lvjjcyef';
  static const String uploadPreset = 'shopnest_unsigned';
  static const String legacyCloudName = 'jevhaphy';
  static const Duration uploadTimeout = Duration(seconds: 60);
  static const Duration musicUploadTimeout = Duration(minutes: 3);
  static const int maxAvatarBytes = 8 * 1024 * 1024;
  static const int maxMusicBytes = 25 * 1024 * 1024;

  final http.Client? _client;

  static Uri get uploadUri =>
      Uri.https('api.cloudinary.com', '/v1_1/$cloudName/image/upload');

  static Uri get musicUploadUri =>
      Uri.https('api.cloudinary.com', '/v1_1/$cloudName/auto/upload');

  static String folderFor(String uid) => 'zomeo/profiles/$uid';

  /// Sharp face-centred avatar rendition. A plain square fill
  /// keeps the whole photo, so a person standing at one side
  /// stayed small and off-centre inside the frame hole. The
  /// face thumbnail crop centres the largest face and zooms out
  /// enough (z_0.65) to keep head and shoulders, at maximum
  /// quality and without upscaling past 720px into blur.
  static String sharpAvatarUrl(String url, {int px = 720}) {
    if (!isValidAvatarUrl(url) || !url.contains('/upload/')) return url;
    return url.replaceFirst(
      '/upload/',
      '/upload/w_$px,h_$px,c_thumb,g_face,z_0.65,f_auto,q_100/',
    );
  }

  static bool isValidAvatarUrl(String url) {
    if (url.isEmpty || url.length > 500) return false;
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'res.cloudinary.com' &&
        (uri.path.startsWith('/$cloudName/') ||
            uri.path.startsWith('/$legacyCloudName/'));
  }

  Future<String> uploadProfileImage(XFile file, String uid) =>
      uploadImage(file, folderFor(uid));

  Future<String> uploadImage(XFile file, String folder) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const CloudinaryException('Selected photo is empty.');
    }
    if (bytes.length > maxAvatarBytes) {
      throw const CloudinaryException(
        'Photo is too large. Choose a photo under 8 MB.',
      );
    }
    try {
      return await _upload(bytes, file.name, folder);
    } on CloudinaryException catch (error) {
      if (!error.message.toLowerCase().contains('folder')) rethrow;
      return _upload(bytes, file.name, null);
    }
  }

  /// Streams the song straight from disk (no whole-file read into memory)
  /// and reports upload progress 0..1 so the UI can show a percentage
  /// instead of a silent spinner for a multi-MB song.
  Future<String> uploadRoomMusicFile({
    required String filePath,
    required int sizeBytes,
    required String filename,
    required String uid,
    void Function(double progress)? onProgress,
  }) async {
    if (sizeBytes <= 0) {
      throw const CloudinaryException('Selected music file is empty.');
    }
    if (sizeBytes > maxMusicBytes) {
      throw const CloudinaryException(
        'Music file is too large. Choose a song under 25 MB.',
      );
    }
    try {
      return await _uploadFile(
        filePath,
        sizeBytes,
        filename,
        'zomeo/room-music/$uid',
        onProgress: onProgress,
      );
    } on CloudinaryException catch (error) {
      if (!error.message.toLowerCase().contains('folder')) rethrow;
      return _uploadFile(
        filePath,
        sizeBytes,
        filename,
        null,
        onProgress: onProgress,
      );
    }
  }

  Future<String> _uploadFile(
    String filePath,
    int sizeBytes,
    String filename,
    String? folder, {
    void Function(double progress)? onProgress,
  }) async {
    var sent = 0;
    final stream = File(filePath).openRead().map((chunk) {
      sent += chunk.length;
      if (sizeBytes > 0) {
        onProgress?.call((sent / sizeBytes).clamp(0, 1).toDouble());
      }
      return chunk;
    });
    final request = http.MultipartRequest('POST', musicUploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile(
          'file',
          stream,
          sizeBytes,
          filename: filename.isEmpty ? 'song.mp3' : filename,
        ),
      );
    if (folder != null) request.fields['folder'] = folder;
    final http.StreamedResponse streamed;
    try {
      streamed = await (_client?.send(request) ?? request.send()).timeout(
        musicUploadTimeout,
      );
    } on TimeoutException {
      throw const CloudinaryException(
        'Music upload timed out. Check internet and try again.',
      );
    } catch (_) {
      throw const CloudinaryException(
        'Music upload failed. Check internet and try again.',
      );
    }
    final body = await streamed.stream.bytesToString().timeout(
      musicUploadTimeout,
    );
    Map<String, dynamic> decoded = {};
    try {
      final value = jsonDecode(body);
      if (value is Map<String, dynamic>) decoded = value;
    } catch (_) {}
    if (streamed.statusCode != 200) {
      final detail = (decoded['error'] as Map?)?['message'] as String? ?? '';
      throw CloudinaryException(
        detail.isEmpty
            ? 'Music upload failed (${streamed.statusCode}). Try again.'
            : 'Music upload failed: $detail',
      );
    }
    final url = decoded['secure_url'];
    if (url is String && isValidAvatarUrl(url)) return url;
    throw const CloudinaryException(
      'Music upload did not return a valid music URL.',
    );
  }

  Future<String> _upload(
    List<int> bytes,
    String filename,
    String? folder, {
    Uri? uri,
    Duration timeout = uploadTimeout,
    String label = 'Photo',
  }) async {
    final request = http.MultipartRequest('POST', uri ?? uploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename.isEmpty ? 'profile.jpg' : filename,
        ),
      );
    if (folder != null) request.fields['folder'] = folder;
    final http.StreamedResponse streamed;
    try {
      streamed = await (_client?.send(request) ?? request.send()).timeout(
        timeout,
      );
    } on TimeoutException {
      throw CloudinaryException(
        '$label upload timed out. Check internet and try again.',
      );
    } catch (_) {
      throw CloudinaryException(
        '$label upload failed. Check internet and try again.',
      );
    }
    final body = await streamed.stream.bytesToString().timeout(timeout);
    Map<String, dynamic> decoded = {};
    try {
      final value = jsonDecode(body);
      if (value is Map<String, dynamic>) decoded = value;
    } catch (_) {}
    if (streamed.statusCode != 200) {
      final detail = (decoded['error'] as Map?)?['message'] as String? ?? '';
      throw CloudinaryException(
        detail.isEmpty
            ? '$label upload failed (${streamed.statusCode}). Try again.'
            : '$label upload failed: $detail',
      );
    }
    final url = decoded['secure_url'];
    if (url is String && isValidAvatarUrl(url)) return url;
    throw CloudinaryException(
      '$label upload did not return a valid ${label == 'Music' ? 'music' : 'image'} URL.',
    );
  }
}
