/// Agora RTC configuration.
///
/// The App ID is a project identifier, not a secret, but it is still
/// injected at build time so the same code can point at a test or a
/// production Agora project without a source change:
///
///   flutter run --dart-define=AGORA_APP_ID=<32-char app id> \
///     --dart-define=AGORA_TOKEN_ENDPOINT=https://.../agoraToken
///
/// Secure mode (production): [tokenEndpoint] points at the token
/// server in `functions/` (or any HTTPS endpoint with the same
/// contract). The app sends its Firebase ID token; the server checks
/// the user and the room, then returns a short-lived Agora token.
/// The Agora App Certificate lives only on that server and must
/// never be added to this app, Firestore, or the release script.
///
/// Free testing mode: create the Agora project WITHOUT enabling the
/// App Certificate / token authentication, then build with
/// --dart-define=AGORA_ALLOW_NO_TOKEN_TESTING=true. The app joins
/// with an empty token. Anyone who knows the App ID and a channel
/// name could join in that mode, so it is for two-phone testing
/// only and must be turned off before a public launch.
///
/// When neither mode is configured the app keeps using the free
/// WebRTC voice engine, so an unconfigured build still has voice.
class AgoraConfig {
  const AgoraConfig._();

  static const String appId = String.fromEnvironment('AGORA_APP_ID');
  static const String tokenEndpoint = String.fromEnvironment(
    'AGORA_TOKEN_ENDPOINT',
  );
  static const bool allowNoTokenTesting = bool.fromEnvironment(
    'AGORA_ALLOW_NO_TOKEN_TESTING',
  );

  /// Set --dart-define=AGORA_VOICE_ENABLED=false to force the WebRTC
  /// engine even when Agora is configured.
  static const bool voiceEnabled = bool.fromEnvironment(
    'AGORA_VOICE_ENABLED',
    defaultValue: true,
  );

  /// App ID with stray whitespace/quotes from the build environment
  /// removed, so a pasted value cannot silently disable Agora.
  static String get appIdValue =>
      appId.trim().replaceAll(RegExp(r'^"|"$'), '').trim();

  static String get tokenEndpointValue =>
      tokenEndpoint.trim().replaceAll(RegExp(r'^"|"$'), '').trim();

  static bool get hasValidAppId =>
      RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(appIdValue);

  static Uri? get tokenEndpointUri {
    final uri = Uri.tryParse(tokenEndpointValue);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  static bool get hasSecureTokenEndpoint => tokenEndpointUri != null;

  static bool get isConfigured =>
      voiceEnabled &&
      hasValidAppId &&
      (hasSecureTokenEndpoint || allowNoTokenTesting);

  static String get tokenMode => hasSecureTokenEndpoint
      ? 'secure token server'
      : allowNoTokenTesting
      ? 'NO-TOKEN TESTING (App Certificate disabled)'
      : 'not configured';

  /// One-line build check for the sound-log diagnostic. The App ID
  /// is masked; it is an identifier, not a secret, but there is no
  /// reason to print it in full in logs or screenshots.
  static String get buildDiagnostic {
    if (!hasValidAppId) {
      return 'Agora NOT configured in this build '
          '(App ID ${appIdValue.length} chars) - WebRTC fallback';
    }
    final id = appIdValue;
    final masked = '${id.substring(0, 4)}...${id.substring(id.length - 4)}';
    return isConfigured
        ? 'Agora configured (App ID $masked, $tokenMode)'
        : 'Agora App ID present ($masked) but no token endpoint and '
              'no-token testing is off - WebRTC fallback';
  }

  /// Deterministic Agora channel for a Firestore room id. Agora
  /// channel names are at most 64 bytes; room ids are short, but a
  /// hash suffix keeps even an over-long id unique after truncation.
  /// The token server in `functions/` uses the same algorithm.
  static String channelFor(String roomId) {
    final cleaned = roomId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final base = cleaned.isEmpty ? 'room' : cleaned;
    final channel = 'mvp_$base';
    if (channel.length <= 64) return channel;
    final suffix = _hash32(roomId).toRadixString(16).padLeft(8, '0');
    return '${channel.substring(0, 55)}_$suffix';
  }

  /// Deterministic positive 31-bit Agora UID for a Firebase UID, so
  /// every phone maps a speaking Agora UID back to the same room
  /// member without storing extra state. The token server uses the
  /// same algorithm and returns this UID with the token.
  static int agoraUidFor(String firebaseUid) {
    var hash = _hash32(firebaseUid);
    // SplitMix-style finalizer so similar Firebase UIDs spread out.
    hash ^= hash >> 16;
    hash = (hash * 0x7feb352d) & 0xffffffff;
    hash ^= hash >> 15;
    final uid = hash & 0x7fffffff;
    return uid == 0 ? 1 : uid;
  }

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
