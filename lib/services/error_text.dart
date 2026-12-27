import 'package:firebase_core/firebase_core.dart';

/// Professional user-facing error text.
///
/// Internal causes (server configuration, data format, raw platform
/// codes) are never shown to the user. Only something the user can
/// act on is named: their connection, their session, an amount, or
/// a daily limit. Everything else is one calm sentence.
String friendlyErrorText(String action, Object error) {
  final subject = _professionalAction(action);
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' =>
        '$subject. Please check your internet connection and try again.',
      'unauthenticated' => '$subject. Please sign in again and try again.',
      'resource-exhausted' =>
        '$subject. The daily limit has been reached. '
            'Please try again later.',
      'not-found' => '$subject. Please check the details and try again.',
      _ => '$subject. Please try again in a moment.',
    };
  }
  if (error is StateError) {
    final message = error.message.trim();
    if (_looksUserFacing(message) &&
        !message.toLowerCase().contains('firestore')) {
      return _sentence(message);
    }
    return '$subject. Please try again in a moment.';
  }
  if (error is Error) {
    return '$subject. Please try again in a moment.';
  }
  var text = error.toString().trim();
  var domainMessage = false;
  var stripped = true;
  while (stripped) {
    stripped = false;
    for (final prefix in [
      'EconomyException: ',
      'CoinSellerException: ',
      'DiamondExchangeException: ',
      'AgencyException: ',
      'CommissionException: ',
      'FamilyException: ',
      'CloudinaryException: ',
      'RoomJoinException: ',
      'Exception: ',
    ]) {
      if (text.startsWith(prefix)) {
        if (prefix != 'Exception: ') domainMessage = true;
        text = text.substring(prefix.length).trim();
        stripped = true;
      }
    }
  }
  final lower = text.toLowerCase();
  if (lower.contains('resource-exhausted') ||
      lower.contains('resource_exhausted') ||
      lower.contains('quota exceeded')) {
    return '$subject. The daily limit has been reached. '
        'Please try again later.';
  }
  if (lower.contains('unavailable') ||
      lower.contains('network') ||
      lower.contains('deadline-exceeded')) {
    return '$subject. Please check your internet connection and try again.';
  }
  // Anything internal or raw never reaches the user.
  const internalWords = [
    'firestore',
    'firebase',
    'permission-denied',
    'permission denied',
    'server rules',
    'publish',
    'screenshot',
    'cloud_firestore',
    'invalid-argument',
    'invalid argument',
    'rangeerror',
    'typeerror',
    'stateerror',
    'exception',
    'stack trace',
    'not in inclusive range',
  ];
  if (text.isEmpty || internalWords.any(lower.contains)) {
    return '$subject. Please try again in a moment.';
  }
  // Domain messages already carry a clean, user-facing reason such
  // as an insufficient balance or an invalid amount.
  if (domainMessage || _looksUserFacing(text)) {
    return _sentence(text);
  }
  return '$subject. Please try again in a moment.';
}

/// Turns an action label into a professional opening sentence:
/// "Transfer failed" becomes "Transfer could not be completed".
String _professionalAction(String action) {
  var text = action.trim();
  if (text.endsWith('.')) text = text.substring(0, text.length - 1).trim();
  if (text.isEmpty) return 'This could not be completed';
  const replacements = {
    ' failed': ' could not be completed',
    ' failure': ' could not be completed',
    ' could not complete': ' could not be completed',
    ' could not send': ' could not be sent',
    ' could not save': ' could not be saved',
    ' could not load': ' could not be loaded',
    ' could not delete': ' could not be deleted',
    ' could not update': ' could not be updated',
    ' could not upload': ' could not be uploaded',
    ' could not clear': ' could not be cleared',
  };
  for (final entry in replacements.entries) {
    if (text.toLowerCase().endsWith(entry.key)) {
      return '${text.substring(0, text.length - entry.key.length)}'
          '${entry.value}';
    }
  }
  return text;
}

bool _looksUserFacing(String text) {
  if (text.length < 12 || text.length > 220) return false;
  if (text.contains('[') || text.contains(']') || text.contains('_')) {
    return false;
  }
  final lower = text.toLowerCase();
  const userWords = [
    'coins',
    'diamonds',
    'balance',
    'amount',
    'please',
    'enter ',
    'select ',
    'check ',
    'not enough',
    'insufficient',
    'invalid',
    'already',
    'only',
    'at least',
    'maximum',
    'minimum',
    'not found',
    'try again',
    'sign in',
    'log in',
    'connection',
    'limit',
  ];
  return userWords.any(lower.contains);
}

String _sentence(String text) {
  final clean = text.trim();
  if (clean.isEmpty) return clean;
  final capitalised = clean[0].toUpperCase() + clean.substring(1);
  return capitalised.endsWith('.') ||
          capitalised.endsWith('!') ||
          capitalised.endsWith('?')
      ? capitalised
      : '$capitalised.';
}
