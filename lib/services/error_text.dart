import 'package:firebase_core/firebase_core.dart';

/// User-facing error text. A Firestore permission-denied is a server
/// rules/data problem, never proof that the app is old or the session
/// expired, so it must not tell the user to update the app or log in
/// again. Only a real unauthenticated error may mention login.
String friendlyErrorText(String action, Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        '$action. Permission was denied by the server rules. '
            'Please publish the latest Firestore rules, then try '
            'again; if it still does not work, please send a '
            'screenshot.',
      'invalid-argument' =>
        '$action. Some saved account data is not in the correct '
            'format. Please send a screenshot so it can be fixed.',
      'unavailable' || 'deadline-exceeded' =>
        '$action. Check your internet connection and try again.',
      'unauthenticated' => '$action. Please log in again and try again.',
      // Spark daily quota: never show the raw RESOURCE_EXHAUSTED
      // text, but say plainly what happened. "Service is busy, try
      // in a little while" sent the user retrying for hours when
      // the free daily limit was simply finished until reset.
      'resource-exhausted' =>
        '$action. Daily free limit is finished for today. '
            'Please try again after the limit resets.',
      _ => '$action. Please try again in a little while.',
    };
  }
  // Programming errors (RangeError, TypeError, StateError, ...) carry
  // raw internal text that must never reach the user.
  if (error is Error) {
    return '$action. Please try again in a little while.';
  }
  var text = error.toString().trim();
  var stripped = true;
  while (stripped) {
    stripped = false;
    for (final prefix in [
      'EconomyException: ',
      'CoinSellerException: ',
      'DiamondExchangeException: ',
      'Exception: ',
    ]) {
      if (text.startsWith(prefix)) {
        text = text.substring(prefix.length);
        stripped = true;
      }
    }
  }
  if (text.isEmpty) return action;
  // Domain exceptions (e.g. EconomyException) already carry a clean,
  // user-facing message. Anything that looks like a raw platform error
  // must never reach the user.
  if (text.contains('resource-exhausted') ||
      text.contains('RESOURCE_EXHAUSTED') ||
      text.contains('Quota exceeded')) {
    return '$action. Daily free limit is finished for today. '
        'Please try again after the limit resets.';
  }
  if (text.contains('RangeError') ||
      text.contains('Invalid value') ||
      text.contains('Not in inclusive range')) {
    return '$action. Please try again in a little while.';
  }
  if (text.contains('cloud_firestore') ||
      text.contains('PERMISSION_DENIED') ||
      text.contains('permission-denied') ||
      text.contains('FirebaseException')) {
    return '$action. Permission was denied by the server rules. '
        'Please publish the latest Firestore rules, then try '
        'again; if it still does not work, please send a '
        'screenshot.';
  }
  if (text.contains('invalid-argument') || text.contains('INVALID_ARGUMENT')) {
    return '$action. Some saved account data is not in the correct '
        'format. Please send a screenshot so it can be fixed.';
  }
  if (text.length > 30) return text;
  return '$action ($text)';
}
