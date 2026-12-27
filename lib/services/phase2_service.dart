import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_config.dart';
import '../models/app_notification.dart';
import '../models/blocked_user.dart';
import '../models/chat_message.dart';
import '../models/community_model.dart';
import '../models/family_model.dart';
import '../models/group_member.dart';
import '../models/moment_comment.dart';
import '../models/moment_model.dart';
import '../models/private_chat.dart';
import '../models/support_message.dart';
import '../models/user_profile.dart';

class FamilyException implements Exception {
  final String message;
  const FamilyException(this.message);

  @override
  String toString() => message;
}

class Phase2Service {
  Phase2Service({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  static const String defaultFamilyId = 'sweet-family';
  static const List<CommunityModel> communityCatalog = [
    CommunityModel(
      id: 'urdu-poetry',
      name: 'Urdu Poetry',
      category: 'Poetry',
      description: 'Ghazal, shayari and late-night mehfil rooms.',
    ),
    CommunityModel(
      id: 'music-lounge',
      name: 'Music Lounge',
      category: 'Music',
      description: 'Singing, karaoke and music hosts.',
    ),
    CommunityModel(
      id: 'pakistan-friends',
      name: 'Pakistan Friends',
      category: 'Social',
      description: 'Gupshup rooms and new friends from Pakistan.',
    ),
    CommunityModel(
      id: 'game-party',
      name: 'Game Party',
      category: 'Games',
      description: 'Ludo rooms, party games and Win Golds events.',
    ),
    CommunityModel(
      id: 'study-together',
      name: 'Study Together',
      category: 'Study',
      description: 'Focus rooms, language practice and study buddies.',
    ),
  ];
  static const List<Map<String, String>> communityEvents = [
    {
      'id': 'friday-ghazal-night',
      'title': 'Friday Ghazal Night',
      'time': 'Friday 9:00 PM PKT',
      'host': 'Urdu Poetry',
    },
    {
      'id': 'family-weekend',
      'title': 'Family Weekend',
      'time': 'Saturday 8:00 PM PKT',
      'host': 'Sweet Family',
    },
    {
      'id': 'new-host-welcome',
      'title': 'New Host Welcome',
      'time': 'Sunday 7:00 PM PKT',
      'host': 'Mini Voice Party Team',
    },
  ];

  static String chatIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static String dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String safeName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'Mini Voice Party user';
    return clean.length > 40 ? clean.substring(0, 40) : clean;
  }

  static String safeAvatarUrl(String url) {
    final clean = url.trim();
    final ok =
        clean.startsWith('https://res.cloudinary.com/lvjjcyef/') ||
        clean.startsWith('https://res.cloudinary.com/jevhaphy/');
    return ok && clean.length <= 500 ? clean : '';
  }

  static String clampText(String text, int max) {
    final clean = text.trim();
    return clean.length > max ? clean.substring(0, max) : clean;
  }

  Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    final copy = Map<String, dynamic>.from(data);
    for (final entry in copy.entries.toList()) {
      if (entry.value is Timestamp) {
        copy[entry.key] = (entry.value as Timestamp).toDate();
      }
    }
    return copy;
  }

  Map<String, dynamic> _notificationData({
    required String recipientUid,
    required UserProfile actor,
    required String type,
    required String title,
    required String body,
    required String relatedId,
  }) {
    return {
      'recipientUid': recipientUid,
      'actorUid': actor.uid,
      'actorName': safeName(actor.nickname),
      'type': type,
      'title': title,
      'body': body.length > 180 ? body.substring(0, 180) : body,
      'relatedId': relatedId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  DocumentReference<Map<String, dynamic>> _notificationRef(String uid) {
    return firestore
        .collection('notifications')
        .doc(uid)
        .collection('items')
        .doc();
  }

  void _addNotification(
    WriteBatch batch, {
    required String recipientUid,
    required UserProfile actor,
    required String type,
    required String title,
    required String body,
    required String relatedId,
  }) {
    if (recipientUid.isEmpty || recipientUid == actor.uid) return;
    batch.set(
      _notificationRef(recipientUid),
      _notificationData(
        recipientUid: recipientUid,
        actor: actor,
        type: type,
        title: title,
        body: body,
        relatedId: relatedId,
      ),
    );
  }

  Stream<List<MomentModel>> momentsStream() {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('moments')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MomentModel.fromMap(doc.id, _withDates(doc.data())))
              .toList(),
        );
  }

  Future<void> notifyBestEffort({
    required String recipientUid,
    required UserProfile actor,
    required String type,
    required String title,
    required String body,
    required String relatedId,
  }) async {
    if (recipientUid.isEmpty || recipientUid == actor.uid) return;
    try {
      await _notificationRef(recipientUid).set(
        _notificationData(
          recipientUid: recipientUid,
          actor: actor,
          type: type,
          title: title,
          body: body,
          relatedId: relatedId,
        ),
      );
    } catch (_) {}
  }

  Future<void> createMoment(
    UserProfile author,
    String text, {
    String imageUrl = '',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty && imageUrl.isEmpty) return;
    // Family DP snapshot for Moments (item 20); a lookup
    // failure never blocks the moment itself.
    var familyName = '';
    var familyAvatarUrl = '';
    if (author.familyId.isNotEmpty) {
      try {
        final snap = await firestore
            .collection('families')
            .doc(author.familyId)
            .get();
        familyName = snap.data()?['name'] is String
            ? snap.data()!['name'] as String
            : '';
        familyAvatarUrl = safeAvatarUrl(
          snap.data()?['avatarUrl'] is String
              ? snap.data()!['avatarUrl'] as String
              : '',
        );
      } catch (_) {}
    }
    await firestore.collection('moments').add({
      'authorUid': author.uid,
      'authorName': safeName(author.nickname),
      'authorCountry': author.country,
      'authorLevel': author.level,
      'authorAvatarUrl': safeAvatarUrl(author.avatarUrl),
      'text': clean.length > 280 ? clean.substring(0, 280) : clean,
      'imageUrl': safeAvatarUrl(imageUrl),
      'familyId': author.familyId,
      'familyName': familyName.length > 30
          ? familyName.substring(0, 30)
          : familyName,
      'familyAvatarUrl': familyAvatarUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<Set<String>> momentLikeIdsStream(String momentId) {
    if (!isReady) return Stream.value({});
    return firestore
        .collection('moments')
        .doc(momentId)
        .collection('likes')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Future<void> toggleMomentLike(MomentModel moment, UserProfile actor) async {
    final ref = firestore
        .collection('moments')
        .doc(moment.id)
        .collection('likes')
        .doc(actor.uid);
    final snapshot = await ref.get();
    if (snapshot.exists) {
      await ref.delete();
      return;
    }
    await ref.set({
      'uid': actor.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await notifyBestEffort(
      recipientUid: moment.authorUid,
      actor: actor,
      type: 'moment_like',
      title: 'New moment like',
      body: '${safeName(actor.nickname)} liked your moment.',
      relatedId: moment.id,
    );
  }

  Stream<List<MomentComment>> momentCommentsStream(String momentId) {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('moments')
        .doc(momentId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => MomentComment.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList()
              .reversed
              .toList(),
        );
  }

  Future<void> addMomentComment(
    MomentModel moment,
    UserProfile author,
    String text,
  ) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final batch = firestore.batch();
    final ref = firestore
        .collection('moments')
        .doc(moment.id)
        .collection('comments')
        .doc();
    batch.set(ref, {
      'authorUid': author.uid,
      'authorName': safeName(author.nickname),
      'authorCountry': author.country,
      'authorLevel': author.level,
      'text': clean.length > 300 ? clean.substring(0, 300) : clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await notifyBestEffort(
      recipientUid: moment.authorUid,
      actor: author,
      type: 'moment_comment',
      title: 'New moment comment',
      body: '${safeName(author.nickname)}: $clean',
      relatedId: moment.id,
    );
  }

  Stream<List<PrivateChat>> privateChatsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
          // Resolve every chat (incl. its unread query) in parallel;
          // sequential awaits kept the loading indicator spinning.
          final resolved = await Future.wait(
            snapshot.docs.map((doc) async {
              final data = doc.data();
              final participants =
                  (data['participants'] as List?)?.cast<String>() ?? [];
              if (participants.length != 2) return null;
              final otherUid = participants.firstWhere(
                (id) => id != uid,
                orElse: () => '',
              );
              if (otherUid.isEmpty) return null;
              final isA = data['participantA'] == uid;
              final otherName = isA
                  ? data['nameB'] as String? ?? 'Mini Voice Party user'
                  : data['nameA'] as String? ?? 'Mini Voice Party user';
              final otherAvatarUrl = isA
                  ? data['avatarB'] as String? ?? ''
                  : data['avatarA'] as String? ?? '';
              final lastAt = data['lastMessageAt'];
              final lastRead = isA ? data['lastReadAtA'] : data['lastReadAtB'];
              var unread = 0;
              // Only count unread when the other side sent after
              // our last read; the old code queried every chat's
              // messages on every chat-list change (quota burn).
              final lastReadAt = lastRead is Timestamp
                  ? lastRead.toDate()
                  : null;
              if (lastAt is Timestamp &&
                  data['lastSenderUid'] != uid &&
                  (lastReadAt == null || lastAt.toDate().isAfter(lastReadAt))) {
                final messages = await doc.reference
                    .collection('messages')
                    .where(
                      'createdAt',
                      isGreaterThan: lastRead is Timestamp
                          ? lastRead
                          : Timestamp.fromMillisecondsSinceEpoch(0),
                    )
                    .limit(99)
                    .get();
                unread = messages.docs
                    .where((message) => message.data()['senderUid'] != uid)
                    .length;
              }
              return PrivateChat(
                id: doc.id,
                otherUid: otherUid,
                otherName: otherName,
                otherAvatarUrl: otherAvatarUrl,
                lastMessage: data['lastMessage'] as String? ?? '',
                lastSenderUid: data['lastSenderUid'] as String? ?? '',
                lastMessageAt: lastAt is Timestamp ? lastAt.toDate() : null,
                unreadCount: unread,
              );
            }),
          );
          final chats = resolved.whereType<PrivateChat>().toList();
          chats.sort((a, b) {
            final aTime =
                a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime =
                b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return chats;
        });
  }

  Stream<List<ChatMessage>> privateMessagesStream(
    String myUid,
    String otherUid,
  ) {
    if (!isReady || myUid.isEmpty || otherUid.isEmpty) {
      return Stream.value([]);
    }
    return firestore
        .collection('chats')
        .doc(chatIdFor(myUid, otherUid))
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.reversed.map((doc) {
            final data = doc.data();
            final created = data['createdAt'];
            return ChatMessage(
              id: doc.id,
              senderUid: data['senderUid'] as String? ?? '',
              sender: data['senderName'] as String? ?? 'Mini Voice Party user',
              text: data['text'] as String? ?? '',
              isMe: data['senderUid'] == myUid,
              createdAt: created is Timestamp ? created.toDate() : null,
              imageUrl: data['imageUrl'] as String? ?? '',
            );
          }).toList(),
        );
  }

  Future<void> sendPrivateMessage({
    required UserProfile sender,
    required UserProfile recipient,
    required String text,
    String imageUrl = '',
  }) async {
    var clean = text.trim();
    if ((clean.isEmpty && imageUrl.isEmpty) || sender.uid == recipient.uid) {
      return;
    }
    // Bad-word filter: mask with the panel list read fresh from
    // appConfig. The masked text is what is stored, shown in the
    // chat list and put in the notification.
    if (clean.isNotEmpty) {
      try {
        final snap = await firestore
            .collection('appConfig')
            .doc('global')
            .get();
        clean = AppConfig.fromMap(snap.data()).maskBadWords(clean);
      } catch (_) {
        clean = const AppConfig().maskBadWords(clean);
      }
    }
    final ids = [sender.uid, recipient.uid]..sort();
    final chatId = chatIdFor(sender.uid, recipient.uid);
    final chatRef = firestore.collection('chats').doc(chatId);
    final messageRef = chatRef.collection('messages').doc();
    final senderIsA = ids[0] == sender.uid;
    final shortText = clean.isEmpty
        ? 'Photo'
        : clean.length > 500
        ? clean.substring(0, 500)
        : clean;
    await firestore.runTransaction((transaction) async {
      final chat = await transaction.get(chatRef);
      if (!chat.exists) {
        transaction.set(chatRef, {
          'participants': ids,
          'participantA': ids[0],
          'participantB': ids[1],
          'nameA': safeName(senderIsA ? sender.nickname : recipient.nickname),
          'nameB': safeName(senderIsA ? recipient.nickname : sender.nickname),
          'avatarA': safeAvatarUrl(
            senderIsA ? sender.avatarUrl : recipient.avatarUrl,
          ),
          'avatarB': safeAvatarUrl(
            senderIsA ? recipient.avatarUrl : sender.avatarUrl,
          ),
          'lastMessage': shortText,
          'lastSenderUid': sender.uid,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastReadAtA': senderIsA
              ? FieldValue.serverTimestamp()
              : Timestamp.fromMillisecondsSinceEpoch(0),
          'lastReadAtB': senderIsA
              ? Timestamp.fromMillisecondsSinceEpoch(0)
              : FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(chatRef, {
          senderIsA ? 'nameA' : 'nameB': safeName(sender.nickname),
          senderIsA ? 'nameB' : 'nameA': safeName(recipient.nickname),
          senderIsA ? 'avatarA' : 'avatarB': safeAvatarUrl(sender.avatarUrl),
          senderIsA ? 'avatarB' : 'avatarA': safeAvatarUrl(recipient.avatarUrl),
          'lastMessage': shortText,
          'lastSenderUid': sender.uid,
          'lastMessageAt': FieldValue.serverTimestamp(),
          senderIsA ? 'lastReadAtA' : 'lastReadAtB':
              FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(messageRef, {
        'senderUid': sender.uid,
        'senderName': safeName(sender.nickname),
        'text': shortText,
        'imageUrl': safeAvatarUrl(imageUrl),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    unawaited(
      notifyBestEffort(
        recipientUid: recipient.uid,
        actor: sender,
        type: 'private_message',
        title: 'New message',
        body: '${safeName(sender.nickname)}: $shortText',
        relatedId: chatId,
      ),
    );
  }

  Future<void> markPrivateChatRead(String myUid, String otherUid) async {
    if (!isReady || myUid.isEmpty || otherUid.isEmpty) return;
    final ids = [myUid, otherUid]..sort();
    final ref = firestore.collection('chats').doc(chatIdFor(myUid, otherUid));
    final snapshot = await ref.get();
    if (!snapshot.exists) return;
    await ref.update({
      ids[0] == myUid ? 'lastReadAtA' : 'lastReadAtB':
          FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AppNotification>> notificationsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('notifications')
        .doc(uid)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    AppNotification.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList(),
        );
  }

  Stream<int> unreadNotificationsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(0);
    // Badge count only: query unread docs directly (capped) instead
    // of streaming the latest 100 notifications on every app start.
    // That stream alone cost up to 100 reads per login on Spark.
    return firestore
        .collection('notifications')
        .doc(uid)
        .collection('items')
        .where('read', isEqualTo: false)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markNotificationRead(String uid, String notificationId) {
    return firestore
        .collection('notifications')
        .doc(uid)
        .collection('items')
        .doc(notificationId)
        .update({'read': true, 'readAt': FieldValue.serverTimestamp()});
  }

  Future<void> markAllNotificationsRead(
    String uid,
    List<AppNotification> items,
  ) async {
    final unread = items.where((item) => !item.read).take(400).toList();
    if (unread.isEmpty) return;
    final batch = firestore.batch();
    for (final item in unread) {
      batch.update(
        firestore
            .collection('notifications')
            .doc(uid)
            .collection('items')
            .doc(item.id),
        {'read': true, 'readAt': FieldValue.serverTimestamp()},
      );
    }
    await batch.commit();
  }

  /// Family banane ki qeemat (client spec item 20).
  static const int familyCreateCoins = 200000;

  static String familyNameKey(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Professional validation, raw wording kabhi nahi.
  static String? familyNameError(String name) {
    final clean = name.trim();
    if (clean.length < 3 || clean.length > 30) {
      return 'Family name must be 3 to 30 characters.';
    }
    if (familyNameKey(clean) == 'sweet family') {
      return 'This family name is already taken. Please choose another name.';
    }
    return null;
  }

  Future<void> ensureDefaultFamily(UserProfile creator) async {
    if (!isReady) return;
    final ref = firestore.collection('families').doc(defaultFamilyId);
    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) return;
      transaction.set(ref, {
        'name': 'Sweet Family',
        'nameLower': 'sweet family',
        'description':
            'A friendly Mini Voice Party family for hosts and listeners.',
        'ownerUid': creator.uid,
        'announcement':
            'Family night every Friday at 9 PM. Be kind and support hosts.',
        'backgroundIndex': 0,
        'backgroundImageUrl': '',
        'avatarUrl': '',
        'level': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<FamilyModel?> familyStream([String familyId = defaultFamilyId]) {
    if (!isReady || familyId.isEmpty) return Stream.value(null);
    return firestore
        .collection('families')
        .doc(familyId)
        .snapshots()
        .map(
          (snapshot) => snapshot.exists && snapshot.data() != null
              ? FamilyModel.fromMap(snapshot.id, snapshot.data()!)
              : null,
        );
  }

  /// All families (rankings + family list), newest first.
  Stream<List<FamilyModel>> familiesStream() {
    if (!isReady) return Stream.value(const []);
    return firestore.collection('families').limit(50).snapshots().map((
      snapshot,
    ) {
      final families = snapshot.docs
          .map((doc) => FamilyModel.fromMap(doc.id, doc.data()))
          .toList();
      families.sort((a, b) => a.name.compareTo(b.name));
      return families;
    });
  }

  Stream<List<GroupMember>> familyMembersStream([
    String familyId = defaultFamilyId,
  ]) {
    if (!isReady || familyId.isEmpty) return Stream.value([]);
    return firestore
        .collection('families')
        .doc(familyId)
        .collection('members')
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final members = snapshot.docs
              .map((doc) => GroupMember.fromMap(doc.id, doc.data()))
              .toList();
          members.sort((a, b) => b.checkInCount.compareTo(a.checkInCount));
          return members;
        });
  }

  /// Create a family for exactly 200,000 coins (item 20):
  /// wallet deduct + ledger + unique name + owner member +
  /// user familyId, one transaction. Idempotent per key:
  /// double-tap/retry never deducts twice. Balance kam ho to
  /// professional message, koi partial write nahi.
  Future<String> createFamily({
    required UserProfile profile,
    required String name,
    String description = '',
    String avatarUrl = '',
    required String idempotencyKey,
  }) async {
    if (!isReady) {
      throw const FamilyException('Family is not ready yet. Please try again.');
    }
    final nameError = familyNameError(name);
    if (nameError != null) throw FamilyException(nameError);
    final cleanName = name.trim();
    final nameKey = familyNameKey(cleanName);
    final familyId = 'fam_$idempotencyKey';
    final ledgerId = 'family_create_$idempotencyKey';
    final familyRef = firestore.collection('families').doc(familyId);
    final nameRef = firestore.collection('familyNames').doc(nameKey);
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final userRef = firestore.collection('users').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final memberRef = familyRef.collection('members').doc(profile.uid);
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(familyRef),
        transaction.get(nameRef),
        transaction.get(walletRef),
        transaction.get(userRef),
      ]);
      if (reads[0].exists) {
        // Same intent retry: already created, no second deduct.
        if ((reads[0].data()?['ownerUid'] ?? '') == profile.uid) return;
        throw const FamilyException(
          'This family could not be created. Please try again.',
        );
      }
      if (reads[1].exists) {
        throw const FamilyException(
          'This family name is already taken. Please choose another name.',
        );
      }
      final currentFamilyId = reads[3].data()?['familyId'];
      if (currentFamilyId is String && currentFamilyId.isNotEmpty) {
        throw const FamilyException(
          'You are already in a family. Leave it first, then create '
          'your own family.',
        );
      }
      if (!reads[2].exists) {
        throw const FamilyException(
          'Your wallet is not ready yet. Open Wallet once, then try again.',
        );
      }
      final coinsRaw = reads[2].data()?['coins'];
      final coins = coinsRaw is num
          ? coinsRaw.toInt()
          : int.tryParse('$coinsRaw') ?? 0;
      if (coins < familyCreateCoins) {
        throw FamilyException(
          'Creating a family needs 200,000 coins. You have $coins '
          'coins — ${familyCreateCoins - coins} more are needed.',
        );
      }
      transaction.update(walletRef, {
        'coins': coins - familyCreateCoins,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'family_create',
        'label': 'Family created: $cleanName',
        'amountCoins': -familyCreateCoins,
        'amountBeans': 0,
        'relatedId': familyId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(familyRef, {
        'name': cleanName,
        'nameLower': nameKey,
        'description': clampText(description, 160),
        'ownerUid': profile.uid,
        'announcement': '',
        'backgroundIndex': 0,
        'backgroundImageUrl': '',
        'avatarUrl': safeAvatarUrl(avatarUrl),
        'level': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(nameRef, {
        'familyId': familyId,
        'ownerUid': profile.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(memberRef, {
        'uid': profile.uid,
        'nickname': safeName(profile.nickname),
        'country': profile.country,
        'level': profile.level,
        'role': 'owner',
        'avatarUrl': safeAvatarUrl(profile.avatarUrl),
        'lastCheckInDate': '',
        'checkInCount': 0,
        'joinedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(userRef, {
        'familyId': familyId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return familyId;
  }

  Future<void> joinFamily(UserProfile profile, FamilyModel family) async {
    if (family.id == defaultFamilyId) await ensureDefaultFamily(profile);
    if (profile.familyId.isNotEmpty && profile.familyId != family.id) {
      throw const FamilyException(
        'You are already in a family. Leave it first, then join '
        'another family.',
      );
    }
    final batch = firestore.batch();
    batch.set(
      firestore
          .collection('families')
          .doc(family.id)
          .collection('members')
          .doc(profile.uid),
      {
        'uid': profile.uid,
        'nickname': safeName(profile.nickname),
        'country': profile.country,
        'level': profile.level,
        'role': family.ownerUid == profile.uid ? 'owner' : 'member',
        'avatarUrl': safeAvatarUrl(profile.avatarUrl),
        'lastCheckInDate': '',
        'checkInCount': 0,
        'joinedAt': FieldValue.serverTimestamp(),
      },
    );
    batch.update(firestore.collection('users').doc(profile.uid), {
      'familyId': family.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _addNotification(
      batch,
      recipientUid: family.ownerUid,
      actor: profile,
      type: 'family_join',
      title: 'New family member',
      body: '${profile.nickname} joined ${family.name}.',
      relatedId: family.id,
    );
    await batch.commit();
  }

  Future<void> leaveFamily(
    UserProfile profile, [
    String familyId = defaultFamilyId,
  ]) async {
    final batch = firestore.batch();
    batch.delete(
      firestore
          .collection('families')
          .doc(familyId)
          .collection('members')
          .doc(profile.uid),
    );
    batch.update(firestore.collection('users').doc(profile.uid), {
      'familyId': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Owner disbands own family: members, name reservation and
  /// family doc removed together; owner familyId cleared.
  /// Sweet Family (default) can never be disbanded.
  Future<void> disbandFamily(UserProfile profile, FamilyModel family) async {
    if (family.id == defaultFamilyId) {
      throw const FamilyException('Sweet Family cannot be disbanded.');
    }
    if (family.ownerUid != profile.uid) {
      throw const FamilyException(
        'Only the family owner can disband this family.',
      );
    }
    final members = await firestore
        .collection('families')
        .doc(family.id)
        .collection('members')
        .limit(100)
        .get();
    final batch = firestore.batch();
    for (final doc in members.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(
      firestore.collection('familyNames').doc(familyNameKey(family.name)),
    );
    batch.delete(firestore.collection('families').doc(family.id));
    batch.update(firestore.collection('users').doc(profile.uid), {
      'familyId': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<bool> checkInFamily(
    UserProfile profile, [
    String familyId = defaultFamilyId,
  ]) async {
    final ref = firestore
        .collection('families')
        .doc(familyId)
        .collection('members')
        .doc(profile.uid);
    final today = dateKey(DateTime.now());
    return firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) return false;
      final data = snapshot.data() ?? {};
      if (data['lastCheckInDate'] == today) return false;
      transaction.update(ref, {
        'lastCheckInDate': today,
        'checkInCount': ((data['checkInCount'] as num?)?.toInt() ?? 0) + 1,
      });
      return true;
    });
  }

  Future<bool> summonFamily(
    UserProfile profile,
    List<GroupMember> members, [
    FamilyModel? family,
  ]) async {
    final familyId = family?.id ?? defaultFamilyId;
    final familyName = family?.name ?? 'Sweet Family';
    final today = dateKey(DateTime.now());
    final ref = firestore
        .collection('families')
        .doc(familyId)
        .collection('summons')
        .doc('${profile.uid}_$today');
    final existing = await ref.get();
    if (existing.exists) return false;
    final batch = firestore.batch();
    batch.set(ref, {
      'senderUid': profile.uid,
      'senderName': safeName(profile.nickname),
      'message': '${profile.nickname} is calling $familyName to the room.',
      'dateKey': today,
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (final member in members.take(100)) {
      _addNotification(
        batch,
        recipientUid: member.uid,
        actor: profile,
        type: 'family_summon',
        title: 'Clan summon',
        body: '${profile.nickname} is calling $familyName to the room.',
        relatedId: familyId,
      );
    }
    await batch.commit();
    return true;
  }

  Stream<bool> familySummonedTodayStream(
    String uid, [
    String familyId = defaultFamilyId,
  ]) {
    if (!isReady || uid.isEmpty) return Stream.value(false);
    return firestore
        .collection('families')
        .doc(familyId)
        .collection('summons')
        .doc('${uid}_${dateKey(DateTime.now())}')
        .snapshots()
        .map((snapshot) => snapshot.exists);
  }

  Future<void> updateFamilySettings({
    String familyId = defaultFamilyId,
    required int backgroundIndex,
    required String announcement,
    String? backgroundImageUrl,
    String? avatarUrl,
  }) {
    return firestore.collection('families').doc(familyId).update({
      'backgroundIndex': backgroundIndex,
      if (backgroundImageUrl != null) 'backgroundImageUrl': backgroundImageUrl,
      if (avatarUrl != null) 'avatarUrl': safeAvatarUrl(avatarUrl),
      'announcement': announcement.trim().length > 240
          ? announcement.trim().substring(0, 240)
          : announcement.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<GroupMember>> communityMembersStream(String communityId) {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('communities')
        .doc(communityId)
        .collection('members')
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GroupMember.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> joinCommunity(
    CommunityModel community,
    UserProfile profile,
  ) async {
    final communityRef = firestore.collection('communities').doc(community.id);
    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(communityRef);
      if (!snapshot.exists) {
        transaction.set(communityRef, {
          'name': community.name,
          'category': community.category,
          'description': community.description,
          'createdByUid': profile.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(communityRef.collection('members').doc(profile.uid), {
        'uid': profile.uid,
        'nickname': profile.nickname,
        'country': profile.country,
        'level': profile.level,
        'role': 'member',
        'avatarUrl': profile.avatarUrl,
        'joinedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> leaveCommunity(String communityId, String uid) {
    return firestore
        .collection('communities')
        .doc(communityId)
        .collection('members')
        .doc(uid)
        .delete();
  }

  Stream<Set<String>> eventReminderIdsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value({});
    return firestore
        .collection('users')
        .doc(uid)
        .collection('reminders')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Future<void> toggleEventReminder(
    UserProfile profile,
    Map<String, String> event,
    bool reminded,
  ) async {
    final ref = firestore
        .collection('users')
        .doc(profile.uid)
        .collection('reminders')
        .doc(event['id']);
    if (reminded) {
      await ref.delete();
      return;
    }
    await ref.set({
      'eventId': event['id'],
      'title': event['title'],
      'time': event['time'],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<BlockedUser>> blockedUsersStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('blocks')
        .doc(uid)
        .collection('blocked')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BlockedUser.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> blockUser(UserProfile me, UserProfile target) async {
    if (me.uid == target.uid) return;
    final batch = firestore.batch();
    batch.set(
      firestore
          .collection('blocks')
          .doc(me.uid)
          .collection('blocked')
          .doc(target.uid),
      {
        'uid': target.uid,
        'nickname': target.nickname,
        'country': target.country,
        'level': target.level,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    batch.delete(
      firestore
          .collection('users')
          .doc(me.uid)
          .collection('following')
          .doc(target.uid),
    );
    batch.delete(
      firestore
          .collection('users')
          .doc(target.uid)
          .collection('followers')
          .doc(me.uid),
    );
    await batch.commit();
  }

  Future<void> unblockUser(String uid, String targetUid) {
    return firestore
        .collection('blocks')
        .doc(uid)
        .collection('blocked')
        .doc(targetUid)
        .delete();
  }

  Future<void> report({
    required UserProfile reporter,
    required String targetType,
    required String targetUid,
    required String targetId,
    required String reason,
    String details = '',
  }) {
    return firestore.collection('reports').add({
      'reporterUid': reporter.uid,
      'reporterName': safeName(reporter.nickname),
      'targetType': targetType,
      'targetUid': clampText(targetUid, 160),
      'targetId': clampText(targetId, 160),
      'reason': clampText(reason, 120),
      'details': details.trim().length > 500
          ? details.trim().substring(0, 500)
          : details.trim(),
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupportMessage>> supportMessagesStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('supportMessages')
        .where('senderUid', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final messages = snapshot.docs
              .map(
                (doc) => SupportMessage.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList();
          messages.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return messages;
        });
  }

  Future<void> sendSupportMessage({
    required UserProfile sender,
    required String team,
    required String category,
    required String message,
  }) {
    final clean = message.trim();
    if (clean.isEmpty) return Future.value();
    return firestore.collection('supportMessages').add({
      'senderUid': sender.uid,
      'senderName': safeName(sender.nickname),
      'team': clampText(team, 60),
      'category': category,
      'message': clean.length > 500 ? clean.substring(0, 500) : clean,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
