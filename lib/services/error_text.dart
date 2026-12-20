import 'package:firebase_core/firebase_core.dart';

/// User-facing error text. A Firestore permission-denied is a server
/// rules/data problem, never proof that the app is old or the session
/// expired, so it must not tell the user to update the app or log in
/// again. Only a real unauthenticated error may mention login.
String friendlyErrorText(String action, Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        '$action nahi ho saka. Thodi dair baad dobara try karo; '
            'phir bhi na ho to screenshot bhej do.',
      'unavailable' || 'deadline-exceeded' =>
        '$action nahi ho saka. Internet check karke dobara try karo.',
      'unauthenticated' => '$action nahi ho saka. Dobara login karke try karo.',
      _ => '$action nahi ho saka. Thodi dair baad dobara try karo.',
    };
  }
  final text = error.toString().trim();
  if (text.isEmpty) return action;
  // Domain exceptions (e.g. EconomyException) already carry a clean,
  // user-facing message. Anything that looks like a raw platform error
  // must never reach the user.
  if (text.contains('cloud_firestore') ||
      text.contains('PERMISSION_DENIED') ||
      text.contains('permission-denied') ||
      text.contains('FirebaseException')) {
    return '$action nahi ho saka. Thodi dair baad dobara try karo; '
        'phir bhi na ho to screenshot bhej do.';
  }
  if (text.length > 30) return text;
  return '$action ($text)';
}
