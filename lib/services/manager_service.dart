import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../data/economy_catalog.dart';
import '../models/admin_user.dart';
import '../models/store_item.dart';
import '../models/user_profile.dart';
import 'email_index.dart';

class ManagerService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<UserProfile?> findUser(String query) async {
    final q = query.trim();
    if (q.isEmpty) return null;
    if (q.contains('@')) {
      final index = await _db
          .collection('emailIndex')
          .doc(emailIndexId(q))
          .get();
      final uid = index.data()?['uid'] as String? ?? '';
      if (uid.isEmpty) return null;
      final snap = await _db.collection('users').doc(uid).get();
      if (!snap.exists) return null;
      final data = Map<String, dynamic>.from(snap.data()!);
      data['email'] = q.toLowerCase();
      return UserProfile.fromMap(snap.id, data);
    }
    var snap = await _db.collection('users').doc(q).get();
    if (snap.exists) return UserProfile.fromMap(snap.id, snap.data()!);
    var qs = await _db
        .collection('users')
        .where('zomeoId', isEqualTo: q)
        .limit(1)
        .get();
    if (qs.docs.isNotEmpty)
      return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    qs = await _db
        .collection('users')
        .where('nicknameLower', isEqualTo: q.toLowerCase())
        .limit(1)
        .get();
    if (qs.docs.isNotEmpty)
      return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    return null;
  }

  void _scope(AdminUser manager, UserProfile target) {
    if (!manager.canManageCountry(target.country)) {
      throw Exception(
        'This ID is outside your country scope (${manager.country}).',
      );
    }
  }

  Future<void> grantItem({
    required AdminUser manager,
    required UserProfile target,
    required StoreItem item,
    int days = 30,
  }) async {
    _scope(manager, target);
    if ((item.category == 'VIP' || item.category == 'SVIP') &&
        !manager.isGlobalManager) {
      throw Exception('Only global manager can grant VIP/SVIP.');
    }
    final effectiveDays = item.perDay ? days : 0;
    final ref = _db
        .collection('users')
        .doc(target.uid)
        .collection('inventory')
        .doc(item.id);
    await ref.set({
      'itemId': item.id,
      'name': item.name,
      'category': item.category,
      'price': item.price,
      'perDay': item.perDay,
      'lastTransactionId':
          'manager_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}',
      'acquiredAt': FieldValue.serverTimestamp(),
      'expiresAt': effectiveDays <= 0
          ? null
          : Timestamp.fromDate(
              DateTime.now().add(Duration(days: effectiveDays)),
            ),
      'grantedBy': manager.uid,
      'grantSource': 'manager_panel',
    }, SetOptions(merge: true));
  }

  Future<void> grantTier({
    required AdminUser manager,
    required UserProfile target,
    required bool svip,
    required int tier,
  }) {
    if (!manager.isGlobalManager)
      throw Exception('Only global manager can grant VIP/SVIP.');
    return grantItem(
      manager: manager,
      target: target,
      item: svip ? EconomyCatalog.svipItem(tier) : EconomyCatalog.vipItem(tier),
      days: 30,
    );
  }

  Future<void> setTags({
    required AdminUser manager,
    required UserProfile target,
    required List<String> tags,
    String agencyId = '',
    String bdId = '',
  }) async {
    _scope(manager, target);
    await _db.collection('users').doc(target.uid).update({
      'tags': tags.take(3).toList(),
      if (agencyId.isNotEmpty) 'agencyId': agencyId,
      if (bdId.isNotEmpty) 'bdId': bdId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> ban({
    required AdminUser manager,
    required UserProfile target,
    required int days,
    required String reason,
  }) async {
    _scope(manager, target);
    if (days != 3 && days != 7) throw Exception('Ban must be 3 or 7 days.');
    await _db.collection('moderation').doc(target.uid).set({
      'uid': target.uid,
      'status': 'suspended',
      'reason': reason.trim().isEmpty ? 'Manager panel ban' : reason.trim(),
      'suspendedBy': manager.uid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': Timestamp.fromDate(
        DateTime.now().add(Duration(days: days)),
      ),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unban({
    required AdminUser manager,
    required UserProfile target,
  }) async {
    _scope(manager, target);
    await _db.collection('moderation').doc(target.uid).set({
      'uid': target.uid,
      'status': 'active',
      'reason': '',
      'suspendedBy': manager.uid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> changeZomeoId({
    required AdminUser manager,
    required UserProfile target,
    required String newId,
  }) async {
    if (!manager.isGlobalManager)
      throw Exception('Only global manager can change ID number.');
    final id = newId.trim();
    if (!RegExp(r'^[1-9]\d{3,11}$').hasMatch(id))
      throw Exception('ID must be 4-12 digits and not start with 0.');
    if (id == target.zomeoId) return;
    await _db.runTransaction((transaction) async {
      final userRef = _db.collection('users').doc(target.uid);
      final current = await transaction.get(userRef);
      final oldId = current.data()?['zomeoId']?.toString() ?? '';
      final reservation = _db.collection('zomeoIds').doc(id);
      final reserved = await transaction.get(reservation);
      if (reserved.exists && reserved.data()?['uid'] != target.uid) {
        throw Exception('This ID is already taken.');
      }
      if (!reserved.exists) {
        transaction.set(reservation, {
          'uid': target.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      if (oldId.isNotEmpty && oldId != id) {
        transaction.delete(_db.collection('zomeoIds').doc(oldId));
      }
      transaction.update(userRef, {
        'zomeoId': id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> transfer({
    required AdminUser manager,
    required UserProfile target,
    required String field,
    required String value,
  }) async {
    if (!manager.isGlobalManager)
      throw Exception(
        'Only global manager can remove/transfer host, agency or BD.',
      );
    if (!['hostAgencyId', 'agencyId', 'bdId'].contains(field))
      throw Exception('Invalid transfer field.');
    await _db.collection('users').doc(target.uid).update({
      field: value.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AdminUser>> panelUsersStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db.collection('adminUsers').snapshots().map((snap) {
      final users = snap.docs
          .map((d) => AdminUser.fromMap(d.id, d.data()))
          .where((u) => u.isManager)
          .toList();
      users.sort((a, b) => a.roleLabel.compareTo(b.roleLabel));
      return users;
    });
  }

  Stream<List<Map<String, dynamic>>> auditStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db
        .collection('adminAuditLog')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }

  Future<void> grantRole({
    required AdminUser manager,
    required UserProfile target,
    required String role,
    required String country,
  }) async {
    if (!manager.isGlobalManager) {
      throw Exception(
        'Only Super Admin / Global Manager can give panel access.',
      );
    }
    if (target.uid == manager.uid) {
      throw Exception('You cannot change your own panel access.');
    }
    final cleanRole = AdminUser.normalizeRole(role);
    if (!AdminUser.managerRoles.contains(cleanRole)) {
      throw Exception('Select a valid role.');
    }
    final isGlobal = AdminUser.isGlobalRole(cleanRole);
    final cleanCountry = isGlobal
        ? ''
        : (country.trim().isEmpty ? target.country : country.trim());
    if (!isGlobal && cleanCountry.isEmpty) {
      throw Exception('Select a country for this role.');
    }
    final batch = _db.batch();
    batch.set(_db.collection('adminUsers').doc(target.uid), {
      'role': cleanRole,
      'country': cleanCountry,
      'global': isGlobal,
      'email': target.email.trim().toLowerCase(),
      'nickname': target.nickname,
      'grantedBy': manager.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(_db.collection('adminAuditLog').doc(), {
      'action': 'grant_role',
      'actorUid': manager.uid,
      'targetUid': target.uid,
      'targetNickname': target.nickname,
      'role': cleanRole,
      'country': cleanCountry,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> revokeRole({
    required AdminUser manager,
    required String targetUid,
    String targetNickname = '',
  }) async {
    if (!manager.isGlobalManager) {
      throw Exception(
        'Only Super Admin / Global Manager can remove panel access.',
      );
    }
    if (targetUid == manager.uid) {
      throw Exception('You cannot remove your own panel access.');
    }
    final batch = _db.batch();
    batch.delete(_db.collection('adminUsers').doc(targetUid));
    batch.set(_db.collection('adminAuditLog').doc(), {
      'action': 'revoke_role',
      'actorUid': manager.uid,
      'targetUid': targetUid,
      'targetNickname': targetNickname,
      'role': '',
      'country': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
