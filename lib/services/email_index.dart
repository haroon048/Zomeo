import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

String emailIndexId(String email) => base64Url
    .encode(utf8.encode(email.trim().toLowerCase()))
    .replaceAll('=', '');

Future<void> writeEmailIndex(FirebaseFirestore firestore, User user) async {
  final email = user.email?.trim().toLowerCase() ?? '';
  if (user.isAnonymous || email.isEmpty) return;
  try {
    await firestore.collection('emailIndex').doc(emailIndexId(email)).set({
      'uid': user.uid,
      'email': email,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (_) {}
}
