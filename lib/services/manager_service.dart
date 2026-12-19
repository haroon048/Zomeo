import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/economy_catalog.dart';
import '../models/admin_user.dart';
import '../models/store_item.dart';
import '../models/user_profile.dart';

class ManagerService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<UserProfile?> findUser(String query) async {
    final q = query.trim();
    if (q.isEmpty) return null;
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
      'expiresAt': days <= 0
          ? null
          : Timestamp.fromDate(DateTime.now().add(Duration(days: days))),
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
    if (!RegExp(r'^\d{4,12}$').hasMatch(id))
      throw Exception('ID must be 4-12 digits.');
    final existing = await _db
        .collection('users')
        .where('zomeoId', isEqualTo: id)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty && existing.docs.first.id != target.uid)
      throw Exception('This ID is already taken.');
    await _db.collection('users').doc(target.uid).update({
      'zomeoId': id,
      'updatedAt': FieldValue.serverTimestamp(),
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
}
