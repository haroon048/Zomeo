import 'package:firebase_core/firebase_core.dart';

String friendlyErrorText(String action, Object error) {
  if (error is FirebaseException) {
    final detail = (error.message ?? '').trim();
    final suffix = detail.isEmpty ? error.code : '${error.code}: $detail';
    return '$action (${suffix.length > 120 ? suffix.substring(0, 120) : suffix})';
  }
  final text = error.toString().trim();
  if (text.isEmpty) return action;
  return '$action (${text.length > 120 ? text.substring(0, 120) : text})';
}
