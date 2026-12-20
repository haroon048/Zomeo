import 'package:flutter/services.dart';

class PickedAudio {
  const PickedAudio({
    required this.path,
    required this.name,
    required this.size,
  });

  final String path;
  final String name;
  final int size;
}

class AudioPickerService {
  static const _channel = MethodChannel('com.zomeo.app/audio_picker');

  static Future<PickedAudio?> pickAudio() async {
    final result = await _channel.invokeMapMethod<String, dynamic>('pickAudio');
    if (result == null) return null;
    return PickedAudio(
      path: result['path'] as String,
      name: result['name'] as String,
      size: (result['size'] as num).toInt(),
    );
  }
}
