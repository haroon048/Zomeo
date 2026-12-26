/// LiveKit Cloud voice configuration.
///
/// The app needs only the token endpoint at build time:
///
///   flutter run --dart-define=LIVEKIT_TOKEN_ENDPOINT=https://.../livekitToken
///
/// The endpoint (token-server/ on Render, or functions/ on Firebase)
/// verifies the Firebase ID token, checks the live room member and
/// mic seat in Firestore, and returns a short-lived LiveKit access
/// token plus the LiveKit WebSocket URL. The LiveKit API key/secret
/// live only on that server and must never be added to this app,
/// Firestore, or the release script.
///
/// When no endpoint is configured the app keeps using the free
/// WebRTC voice engine, so an unconfigured build still has voice.
class LiveKitConfig {
  const LiveKitConfig._();

  static const String tokenEndpoint = String.fromEnvironment(
    'LIVEKIT_TOKEN_ENDPOINT',
  );

  /// Set --dart-define=LIVEKIT_VOICE_ENABLED=false to force the
  /// WebRTC engine even when LiveKit is configured.
  static const bool voiceEnabled = bool.fromEnvironment(
    'LIVEKIT_VOICE_ENABLED',
    defaultValue: true,
  );

  static String get tokenEndpointValue =>
      tokenEndpoint.trim().replaceAll(RegExp(r'^"|"$'), '').trim();

  static Uri? get tokenEndpointUri {
    final uri = Uri.tryParse(tokenEndpointValue);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  static bool get isConfigured => voiceEnabled && tokenEndpointUri != null;

  /// Token-server health URL, pinged when entering a room so a
  /// sleeping free host wakes before the first token request.
  static Uri? get healthUri {
    final uri = tokenEndpointUri;
    if (uri == null) return null;
    return uri.replace(path: '/healthz', query: null);
  }

  static String get buildDiagnostic => isConfigured
      ? 'LiveKit configured (secure token server '
            '${tokenEndpointUri!.host})'
      : 'LiveKit NOT configured in this build '
            '(no token endpoint) - WebRTC fallback';

  /// Deterministic LiveKit room name for a Firestore room id. The
  /// token server uses the same algorithm and rejects any request
  /// whose room name does not match the server-derived value.
  static String roomNameFor(String roomId) {
    final cleaned = roomId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final base = cleaned.isEmpty ? 'room' : cleaned;
    final name = 'mvp_$base';
    if (name.length <= 64) return name;
    final suffix = _hash32(roomId).toRadixString(16).padLeft(8, '0');
    return '${name.substring(0, 55)}_$suffix';
  }

  /// LiveKit participant identity is the Firebase UID itself: unique
  /// per account, and speaking events map straight back to the room
  /// member with no extra state.
  static String identityFor(String firebaseUid) => firebaseUid;

  static int _hash32(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit & 0xff;
      hash = (hash * 0x01000193) & 0xffffffff;
      hash ^= (unit >> 8) & 0xff;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}
