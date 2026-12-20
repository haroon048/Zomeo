import 'dart:async';
import 'dart:convert';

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

  Future<String> uploadRoomMusic(
    List<int> bytes,
    String filename,
    String uid,
  ) async {
    if (bytes.isEmpty) {
      throw const CloudinaryException('Selected music file is empty.');
    }
    if (bytes.length > maxMusicBytes) {
      throw const CloudinaryException(
        'Music file is too large. Choose a song under 25 MB.',
      );
    }
    try {
      return await _upload(
        bytes,
        filename,
        'zomeo/room-music/$uid',
        uri: musicUploadUri,
        timeout: musicUploadTimeout,
        label: 'Music',
      );
    } on CloudinaryException catch (error) {
      if (!error.message.toLowerCase().contains('folder')) rethrow;
      return _upload(
        bytes,
        filename,
        null,
        uri: musicUploadUri,
        timeout: musicUploadTimeout,
        label: 'Music',
      );
    }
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
