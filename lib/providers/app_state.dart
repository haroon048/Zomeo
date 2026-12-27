import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show AppLifecycleState, WidgetsBinding, WidgetsBindingObserver;
import '../core/app_localization.dart';
import '../data/app_catalog.dart';
import '../data/economy_catalog.dart';
import '../data/emoji_reactions.dart';
import '../data/medal_catalog.dart';
import '../models/app_user.dart';
import '../models/room_model.dart';
import '../models/gift_model.dart';
import '../models/global_gift_banner.dart';
import '../models/panel_content.dart';
import '../models/chat_message.dart';
import '../models/equipped_id.dart';
import '../models/transaction_model.dart';
import '../models/mission_model.dart';
import '../models/user_profile.dart';
import '../models/room_member.dart';
import '../models/blocked_user.dart';
import '../models/store_item.dart';
import '../models/wallet_model.dart';
import '../models/admin_user.dart';
import '../models/app_config.dart';
import '../models/moderation_status.dart';
import '../models/host_stats.dart';
import '../services/app_config_service.dart';
import '../services/room_service.dart';
import '../services/profile_stats_service.dart';
import '../services/social_service.dart';
import '../services/phase2_service.dart';
import '../services/hybrid_voice_service.dart';
import '../services/voice_service.dart';
import '../services/room_music_service.dart';
import '../services/economy_service.dart';
import '../services/panel_content_service.dart';
import '../services/phase5_service.dart';
import '../services/push_service.dart';
import '../services/host_stats_service.dart';
import '../widgets/decoration_frame.dart';
import '../services/cloudinary_service.dart';
import '../services/error_text.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// One gift flying from the sender's mic to the recipient's mic
/// during a combo. Seats are mic indexes (-1 = not seated, the
/// room screen flies it from the bottom of the screen instead).
class GiftComboFly {
  final int id;
  final GiftModel gift;
  final int senderSeat;
  final int recipientSeat;
  const GiftComboFly({
    required this.id,
    required this.gift,
    required this.senderSeat,
    required this.recipientSeat,
  });
}

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState() {
    WidgetsBinding.instance.addObserver(this);
    voiceService.onStatus = (status, error) {
      if (_disposed) return;
      voiceStatus = status;
      // Keep the real failure visible until voice actually
      // connects; a later connecting/muted status used to clear
      // it and the room showed no reason at all.
      if (error != null) {
        voiceError = error;
      } else if (status == VoiceStatus.connected ||
          status == VoiceStatus.muted) {
        voiceError = null;
      }
      voiceDiagnostic = voiceService.diagnostic;
      notifyListeners();
    };
    voiceService.onDiagnostic = (diagnostic) {
      if (_disposed || voiceDiagnostic == diagnostic) return;
      voiceDiagnostic = diagnostic;
      notifyListeners();
    };
    voiceService.onSpeaking = (uids) {
      if (_disposed) return;
      if (uids.length == speakingUids.length &&
          uids.containsAll(speakingUids)) {
        return;
      }
      speakingUids = uids;
      notifyListeners();
    };
    voiceService.onSpeakingLevels = (levels) {
      if (_disposed) return;
      voiceDiagnostic = voiceService.diagnostic;
      // Quantize levels: glow only needs coarse steps, and notifying on
      // every 250ms stats poll rebuilt the whole room 8x per second.
      final quantized = {
        for (final e in levels.entries) e.key: (e.value * 10).round() / 10,
      };
      var same = quantized.length == speakingLevels.length;
      if (same) {
        for (final e in quantized.entries) {
          if (speakingLevels[e.key] != e.value) {
            same = false;
            break;
          }
        }
      }
      if (same) return;
      speakingLevels = quantized;
      notifyListeners();
    };
    roomMusicService.onCompleted = () {
      if (_disposed) return;
      final room = currentRoom;
      final music = roomMusic;
      if (room != null &&
          music != null &&
          music.ownerUid == authUid &&
          music.playing) {
        stopRoomMusic().catchError((_) {});
      }
    };
  }

  bool _disposed = false;
  bool _notifyScheduled = false;

  /// Coalesce bursts of notifications into one rebuild per microtask
  /// turn. At startup a dozen Firestore listeners fire together and
  /// each one used to rebuild the whole app, which looked like a hang.
  @override
  void notifyListeners() {
    if (_disposed || _notifyScheduled) return;
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      if (!_disposed) super.notifyListeners();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.detached) {
      // Best-effort clean leave; if this never runs (app killed), the
      // heartbeat going stale frees the seat for everyone else.
      if (inRoom) leaveRoom(silent: true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.resumed) {
      _sendPresenceHeartbeat();
      if (state == AppLifecycleState.resumed) _expireStaleMembers();
    }
  }

  void _startPresenceHeartbeat(String roomId, String uid) {
    _presenceHeartbeat?.cancel();
    _sendPresenceHeartbeat();
    _presenceHeartbeat = Timer.periodic(
      // 90s: every heartbeat write is a read for every room
      // listener, so this alone burned Spark quota fast. Paired
      // with RoomMember.staleAfter 240s (two missed beats still
      // alive), the rules cleanup threshold and the token
      // server MEMBER_STALE_MS - keep all four in step.
      const Duration(seconds: 90),
      (_) => _sendPresenceHeartbeat(),
    );
  }

  void _stopPresenceHeartbeat() {
    _presenceHeartbeat?.cancel();
    _presenceHeartbeat = null;
  }

  final Map<String, DateTime> _lastPresenceRepairAt = {};

  /// A join banner must never stay over a user who is in the room:
  /// once presence/seat/member sync succeeds, the stale transient
  /// "Could not join" error is cleared.
  void _clearStaleJoinError() {
    final error = backendError;
    if (error != null && error.startsWith('Could not join')) {
      backendError = null;
    }
  }

  void _repairPresence() {
    if (_kickedFromRoomId != null && _kickedFromRoomId == currentRoom?.id) {
      return;
    }
    final room = currentRoom;
    final profile = myProfile;
    if (room == null || !room.isReal || profile == null || !inRoom) return;
    final now = DateTime.now();
    final last = _lastPresenceRepairAt[room.id];
    if (last != null && now.difference(last) < const Duration(seconds: 10)) {
      return;
    }
    _lastPresenceRepairAt[room.id] = now;
    final session = _roomSession;
    () async {
      try {
        await roomService.joinRoom(room, profile);
        if (session != _roomSession || currentRoom?.id != room.id) {
          // Switched/left while repairing: do not leave a ghost
          // presence (and seat) behind in the old room -- unless
          // the user is already back in that same room, where this
          // stale leave would kill the fresh presence.
          if (currentRoom?.id != room.id) {
            try {
              await roomService.leaveRoom(room.id, profile.uid);
            } catch (_) {}
          }
          return;
        }
        if (micIndex >= 0) {
          await roomService.updateSeat(
            roomId: room.id,
            uid: profile.uid,
            seatIndex: micIndex,
            muted: muted,
          );
        }
        _clearStaleJoinError();
        if (!_disposed) notifyListeners();
      } catch (_) {
        // Background repair while already in the room: never banner
        // "Could not join" over a seated user. The heartbeat timer
        // retries presence on its own.
      }
    }();
  }

  void _sendPresenceHeartbeat() {
    if (_kickedFromRoomId != null && _kickedFromRoomId == currentRoom?.id) {
      return;
    }
    final room = currentRoom;
    final uid = authUid;
    if (room == null || !room.isReal || uid == null || !inRoom) return;
    if (Firebase.apps.isEmpty) return;
    roomService.heartbeat(room.id, uid).catchError((Object _) {
      // Member doc missing/offline/legacy-poisoned: without it every
      // message, gift, seat and voice signal is permission-denied.
      _repairPresence();
    });
  }

  void _expireStaleMembers() {
    final room = currentRoom;
    if (room == null || !room.isReal || _lastRawMembers.isEmpty) return;
    final now = DateTime.now();
    final hasStale = _lastRawMembers.any(
      (member) => member.uid != authUid && member.isStaleAt(now),
    );
    if (hasStale) _applyRoomMembers(room, _lastRawMembers);
  }

  void _cleanupStaleMembers(RoomModel room, List<RoomMember> stale) {
    if (Firebase.apps.isEmpty) return;
    final now = DateTime.now();
    for (final member in stale) {
      final last = _staleCleanupAt[member.uid];
      if (last != null && now.difference(last) < const Duration(minutes: 1)) {
        continue;
      }
      _staleCleanupAt[member.uid] = now;
      roomService.cleanupStaleMember(room.id, member.uid).catchError((_) {});
    }
  }

  AppUser me = AppUser(
    id: 0,
    name: 'Mini Voice Party user',
    level: 1,
    country: 'PK',
    bio: 'New to Mini Voice Party.',
  );
  String? authUid;
  String authEmail = '';
  bool isGuest = false;
  int followCount = 0;
  int fansCount = 0;
  int friendsCount = 0;
  int visitorsCount = 0;
  int visitorsBadge = 0;
  UserProfile? myProfile;
  List<RoomModel> liveRooms = [];
  bool roomsLoading = false;
  String? roomsError;
  String? backendError;
  final Set<String> followingUids = {};
  final Set<String> followerUids = {};
  final Set<String> pinnedRoomIds = {};

  /// Pinned room ids, most recently pinned first.
  final List<String> pinnedRoomOrder = [];

  /// Rooms the Global Manager pinned for everyone. These stay on
  /// top of every account's home list, most recently pinned first.
  final Set<String> globalPinnedRoomIds = {};
  final List<String> globalPinnedRoomOrder = [];
  List<RoomMember> roomMembers = [];
  bool roomChatMuted = false;
  String? _kickedFromRoomId;
  final RoomService roomService = RoomService();
  final SocialService socialService = SocialService();
  final Phase2Service phase2Service = Phase2Service();
  // LiveKit Cloud when configured, WebRTC fallback otherwise.
  final HybridVoiceService voiceService = HybridVoiceService();
  final RoomMusicService roomMusicService = RoomMusicService();
  final EconomyService economyService = EconomyService();
  final Phase5Service phase5Service = Phase5Service();
  final PushService pushService = PushService();
  final CloudinaryService cloudinaryService = CloudinaryService();
  final HostStatsService hostStatsService = HostStatsService();
  final AppConfigService appConfigService = AppConfigService();
  List<HostDayStats> hostDays = [];
  List<GiftReceipt> receivedGifts = [];
  DateTime? _liveSessionStart;
  DateTime? _liveCheckpoint;
  Timer? _liveHeartbeat;
  bool get isLiveSeated => _liveSessionStart != null;
  int get liveSessionSeconds => _liveSessionStart == null
      ? 0
      : DateTime.now().difference(_liveSessionStart!).inSeconds;
  int get todayLiveSeconds {
    final now = DateTime.now().toUtc();
    final today = HostStatsCalc.pktDateOnly(now);
    final stored = HostStatsCalc.liveSecondsForRange(
      hostDays,
      today,
      today.add(const Duration(days: 1)),
    );
    final pendingToday = _liveCheckpoint == null
        ? 0
        : HostStatsCalc.splitByPktDay(
                _liveCheckpoint!.toUtc(),
                DateTime.now().toUtc(),
              )
              .where((e) => e.key == HostStatsCalc.pktDateKey(now))
              .fold(0, (a, e) => a + e.value);
    return stored + pendingToday;
  }

  int get weekLiveSeconds {
    final now = DateTime.now().toUtc();
    final start = HostStatsCalc.weekStartPkt(now);
    final stored = HostStatsCalc.liveSecondsForRange(
      hostDays,
      start,
      start.add(const Duration(days: 7)),
    );
    final pending = _liveCheckpoint == null
        ? 0
        : HostStatsCalc.splitByPktDay(
                _liveCheckpoint!.toUtc(),
                DateTime.now().toUtc(),
              )
              .where(
                (e) => e.key.compareTo(HostStatsCalc.dateKeyOfPkt(start)) >= 0,
              )
              .fold(0, (a, e) => a + e.value);
    return stored + pending;
  }

  int get validDaysThisWeek {
    final effective = <String, int>{};
    for (final day in hostDays) {
      effective[day.dateKey] = (effective[day.dateKey] ?? 0) + day.liveSeconds;
    }
    if (_liveCheckpoint != null) {
      for (final entry in HostStatsCalc.splitByPktDay(
        _liveCheckpoint!.toUtc(),
        DateTime.now().toUtc(),
      )) {
        effective[entry.key] = (effective[entry.key] ?? 0) + entry.value;
      }
    }
    return HostStatsCalc.validDaysInWeek(
      effective.entries
          .map((e) => HostDayStats(dateKey: e.key, liveSeconds: e.value))
          .toList(),
      DateTime.now().toUtc(),
    );
  }

  bool get todayIsValidDay => todayLiveSeconds >= HostStatsCalc.validDaySeconds;

  double get todayValidDayProgress =>
      (todayLiveSeconds / HostStatsCalc.validDaySeconds).clamp(0.0, 1.0);
  HostGiftSummary get hostGiftSummary =>
      HostStatsCalc.summarizeGifts(receivedGifts, DateTime.now().toUtc());
  bool avatarUploading = false;
  AdminUser? adminUser;
  bool adminLoaded = false;
  AppConfig appConfig = const AppConfig();
  ModerationStatus? moderationStatus;

  /// The ban that logged this user out. Kept across logout so the
  /// login screen can show why the account is banned and keep the
  /// Contact Manager appeal available there.
  ModerationStatus? banNotice;
  String banEmail = '';
  String banZomeoId = '';
  bool banPopupPending = false;
  String _banPopupShownKey = '';

  void markBanPopupShown() {
    banPopupPending = false;
    _banPopupShownKey = banNotice?.banKey ?? '';
  }

  void clearBanNotice() {
    banNotice = null;
    banEmail = '';
    banZomeoId = '';
    banPopupPending = false;
    _banPopupShownKey = '';
    notifyListeners();
  }

  String _gmRepairAttemptedFor = '';

  /// Tag present but adminUsers role missing/overwritten: restore
  /// the Global Manager role doc so panel actions pass Firestore
  /// rules too, not just the Me row. Rules only allow this self
  /// write when the profile really carries the Global Manager tag.
  void _repairGlobalManagerRole() {
    final uid = authUid;
    if (uid == null || uid.isEmpty || !adminLoaded) return;
    if (!hasGlobalManagerTag || hasManagerTag || hasGlobalManagerRole) {
      return;
    }
    if (_gmRepairAttemptedFor == uid) return;
    _gmRepairAttemptedFor = uid;
    unawaited(
      FirebaseFirestore.instance
          .collection('adminUsers')
          .doc(uid)
          .set({
            'role': 'globalmanager',
            'country': '',
            'global': true,
            'email': authEmail.trim().toLowerCase(),
            'nickname': myProfile?.nickname ?? '',
            'grantedBy': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .catchError((Object _) {
            // Rules not published yet: the panel row still shows
            // from the tag. Keep the attempted flag so profile
            // snapshots do not spam denied writes; the repair
            // retries on the next app start.
          }),
    );
  }

  bool get isAdmin => adminUser?.isAdmin ?? false;
  // The Global Manager tag is panel proof on its own: it can only
  // be granted by a Global Manager (rules block self-editing tags),
  // and an older grant may have left the adminUsers role doc
  // missing or overwritten by another center role. Tag present
  // means the Global Manager Panel row must show in Me, and the
  // role doc is repaired in the background (see
  // _repairGlobalManagerRole).
  // Exact canonical tag only: rules let only a Global Manager
  // add/remove 'Global Manager', so this string is proof. Loose
  // variants are not trusted for panel access.
  bool get hasGlobalManagerTag =>
      myProfile?.tags.any((t) => t.trim() == 'Global Manager') ?? false;
  bool get hasManagerTag =>
      myProfile?.tags.any((t) => t.trim() == 'Manager') ?? false;
  bool get hasGlobalManagerRole => adminUser?.isGlobalManager ?? false;
  // Manager and Global Manager are separate: an ID carrying both
  // tags (the old wrong grant) with a Manager role is a Manager,
  // not a Global Manager. A real Global Manager role doc still
  // counts on its own, so the owner's access never drops.
  bool get isGlobalManager =>
      hasGlobalManagerRole || (hasGlobalManagerTag && !hasManagerTag);

  /// The manager identity panel screens act with. When the tag is
  /// present but the adminUsers role doc is missing/overwritten,
  /// act as Global Manager so the panel opens fully instead of a
  /// dead "access not enabled" screen; Firestore rules still check
  /// the real role doc, which the repair write restores.
  AdminUser? get effectiveAdminUser {
    final admin = adminUser;
    if (admin != null && admin.isGlobalManager) return admin;
    if (!hasGlobalManagerTag || hasManagerTag) return admin;
    final uid = authUid ?? myProfile?.uid ?? admin?.uid ?? '';
    if (uid.isEmpty) return admin;
    return AdminUser(
      uid: uid,
      role: 'globalmanager',
      global: true,
      email: authEmail,
      nickname: myProfile?.nickname ?? admin?.nickname ?? '',
    );
  }

  bool get hasSuperAdminTag =>
      myProfile?.tags.any((t) => t.trim().toLowerCase() == 'super admin') ??
      false;
  bool get hasSuperAdminPanelAccess => adminUser?.isSuperAdmin ?? false;
  // Tag present means the Super Admin panel row must show in Me
  // even if an older grant left the adminUsers role doc missing.
  bool get isSuperAdmin => hasSuperAdminPanelAccess || hasSuperAdminTag;
  // A pure Super Admin (role/tag without the Global Manager role)
  // only gets the Super Admin panel. The Global Manager keeps the
  // Manager and Admin panels too, even when the Super Admin tag is
  // also on the account.
  bool get isPureSuperAdmin => isSuperAdmin && !isGlobalManager;
  bool hasRoleTag(String tag) =>
      myProfile?.tags.any((t) => t.trim().toLowerCase() == tag) ?? false;
  // Hierarchy: Super Admin creates Admin/Agency/BD/Host; Admin
  // Center creates BD/Agency; BD Center creates Agency; Agency
  // Center manages hosts. A role tag also opens its center, so an
  // older grant whose adminUsers role was overwritten still works.
  // The full Manager panel stays with the Global Manager only.
  bool get canSeeManagerPanel => isGlobalManager;
  bool get canSeeManagerRolePanel =>
      isGlobalManager ||
      (adminUser?.isPanelManager ?? false) ||
      hasRoleTag('manager');
  bool get canSeeAdminPanel =>
      isGlobalManager ||
      (adminUser?.isAdminRole ?? false) ||
      hasRoleTag('admin') ||
      const ['moderator', 'cs', 'csleader'].contains(adminUser?.role ?? '');
  bool get canSeeAdminCenter => canSeeAdminPanel;
  bool get canSeeBdCenter =>
      isGlobalManager || (adminUser?.isBd ?? false) || hasRoleTag('bd');
  bool get canSeeAgencyCenter =>
      isGlobalManager ||
      (adminUser?.isAgency ?? false) ||
      hasRoleTag('agency') ||
      (myProfile?.agencyId.trim().isNotEmpty ?? false);
  // Coin Seller panel: the ID with the Coin Seller tag (or the
  // COIN SELLER frame equipped) sells coins and grants VIP 1-4.
  // The Global Manager can also open it.
  bool get canSeeCoinSellerPanel =>
      isGlobalManager ||
      hasRoleTag('coin seller') ||
      hasRoleTag('coin seller vip') ||
      myProfile?.equippedFrameId == 'coin-seller-frame';
  // Coin Reseller panel: only the ID with the Coin Reseller
  // tag (given by the Global Manager) sees it in Me. Removing
  // the tag hides the row again. The Global Manager can also
  // open it to check the panel shape.
  bool get canSeeCoinResellerPanel =>
      isGlobalManager || hasRoleTag('coin reseller');

  /// Maintenance mode from the Global Manager Panel. Normal users see
  /// the maintenance screen; a global manager keeps full access so
  /// the mode can be switched off again from the panel.
  bool get maintenanceBlocked =>
      appConfig.maintenanceMode && !isGlobalManager && !isSuperAdmin;

  int vipPrice(int tier) => appConfig.priceFor(
    svip: false,
    tier: tier,
    fallback: EconomyCatalog.vipPrices[tier.clamp(1, 8) - 1],
  );
  int svipPrice(int tier) => appConfig.priceFor(
    svip: true,
    tier: tier,
    fallback: EconomyCatalog.svipPrices[tier.clamp(1, 5) - 1],
  );
  bool get isSuspended => moderationStatus?.isSuspended ?? false;
  String get suspensionMessage => moderationStatus?.message ?? '';

  /// Muted by the manager panel (for example from a report): room
  /// chat and private chat are blocked until the mute ends.
  bool get isGloballyMuted => moderationStatus?.isMuted ?? false;
  String get globalMuteMessage => moderationStatus?.muteMessage ?? '';
  WalletModel? wallet;

  /// True only after the own wallet stream has delivered a
  /// snapshot (a missing wallet document counts: genuine zero
  /// Exp). Until then own level UI shows a neutral placeholder
  /// instead of a guessed LV 0.
  bool _ownWalletReady = false;
  bool get ownWalletReady => _ownWalletReady || wallet != null;
  List<LedgerEntry> ledgerEntries = [];
  List<InventoryItem> inventoryItems = [];
  String? walletError;
  String? _walletEnsureError;
  VoiceStatus voiceStatus = VoiceStatus.idle;
  String? voiceError;
  String voiceDiagnostic = '';
  Set<String> speakingUids = {};
  Map<String, double> speakingLevels = {};
  bool voiceSpeakerOn = true;
  bool mutedByHost = false;
  Map<String, int> seatRequestByUid = {};
  Map<String, int> seatInviteByUid = {};
  Map<String, String> seatInviteFromByUid = {};
  String? lastEntranceName;
  String lastEntranceVehicleId = '';
  String lastEntranceMicWaveId = '';
  String lastEntranceFrameId = '';
  String lastEntranceAvatarUrl = '';
  String lastEntranceEntryId = '';
  Set<String> _seenEntranceIds = {};
  bool _entranceBaselineDone = false;
  final Map<String, DateTime> _lastEntranceQueuedAt = {};
  int entranceCounter = 0;
  final List<ChatMessage> entranceQueue = [];
  bool _membersBaselineDone = false;
  DateTime? _seatIntentAt;
  int _seatIntentIndex = -1;
  bool _seatIntentMuted = true;
  Timer? _seatIntentTimer;
  List<RoomMember> _lastRawMembers = [];
  String _lastAvatarSyncKey = '';
  Timer? _presenceHeartbeat;
  final Map<String, DateTime> _staleCleanupAt = {};
  Map<String, DateTime?> _memberSeatSince = {};
  int _roomSession = 0;
  DateTime? _roomChatSessionStart;
  Set<String>? _roomChatBaselineIds;

  /// True once the baseline is anchored on this join's own
  /// entrance server time. Until then it is provisional (phone
  /// clock) and is refined when the entrance lands, because the
  /// entrance write is unawaited and can miss the first snapshot.
  bool _roomChatBaselineAnchored = false;
  Timer? _messagesRetryTimer;
  int _messagesRetryAttempt = 0;
  int _messagesGeneration = 0;
  Timer? _membersRetryTimer;
  int _membersRetryAttempt = 0;
  int _membersGeneration = 0;
  Timer? _roomDocRetryTimer;
  int _roomDocRetryAttempt = 0;
  int _roomDocGeneration = 0;
  Timer? _selfMemberRetryTimer;
  int _selfMemberRetryAttempt = 0;
  int _selfMemberGeneration = 0;
  Timer? _roomMusicRetryTimer;
  int _roomMusicRetryAttempt = 0;
  int _roomMusicGeneration = 0;
  // First time this session saw each member on their current seat:
  // stable duplicate-seat ordering when seatSinceAt is missing
  // (older published rules), instead of heartbeat times that move.
  String _lastDecorSyncKey = '';
  DateTime? _lastDecorSyncAt;
  final Set<String> _localSentRoomMessageIds = {};
  final List<ChatMessage> _pendingRoomChat = [];
  // Optimistic seat sending boxes: shown the moment Send is tapped,
  // for every selected seated recipient at once, instead of waiting
  // for each gift transaction + chat stream round-trip in sequence.
  final Map<String, ChatMessage> _optimisticSeatGifts = {};
  // Latest confirmed gift per recipient in THIS room session. The
  // sending box stays under the recipient's seat for as long as this
  // user stays in the room; leaving clears it, so re-entering never
  // replays an old sending until a new gift is sent in the new
  // session. Keyed by recipient uid, or 'name:<name>' for gift lines
  // written before recipientUid existed.
  final Map<String, ChatMessage> _sessionSeatGifts = {};
  // Ayome seat gift total: every gift to a seated user in this
  // room session adds up under their seat (600 + 1000 = 1.6k).
  // Confirmed gifts are counted once by message id; the sender's
  // own in-flight gift adds optimistically, then moves to the
  // confirmed total when its chat line lands, never double.
  final Map<String, int> _sessionSeatGiftTotals = {};
  final Set<String> _countedSeatGiftIds = {};
  final Map<
    String,
    ({
      int amount,
      bool selfGift,
      int baseSent,
      int baseReceived,
      bool confirmed,
    })
  >
  _optimisticGiftTotals = {};
  final Map<String, int> _optimisticSeatGiftAmounts = {};
  // Centre gift popup: the gift just sent (its real artwork, e.g.
  // Lion), who sent it, to whom and for how much. Shows briefly
  // for everyone in the room, then hides itself.
  ChatMessage? giftPopupMessage;
  int giftPopupCounter = 0;
  Timer? _giftPopupTimer;
  // Ayome-style gift combo: after Send the panel closes and a pink
  // Combo button stays in the room. Every tap re-sends the same
  // gift to the same people at once (optimistic chat line, seat
  // total, popup and a gift flying mic-to-mic), the blue banner
  // counts x2, x3... with the running +coins total, and milestone
  // numbers flash in the centre. Idle for a few seconds, leaving
  // the room, or running out of coins ends the combo.
  GiftModel? giftComboGift;
  List<({String uid, String name})> giftComboRecipients = const [];
  int giftComboQuantity = 1;
  int giftComboCount = 0;
  int giftComboTotalCoins = 0;
  int? giftComboMilestone;
  String? giftComboNotice;
  final List<GiftComboFly> giftComboFlies = [];
  Timer? _giftComboTimer;
  Timer? _giftComboMilestoneTimer;
  Timer? _giftComboNoticeTimer;
  int _giftComboReservedCoins = 0;
  int _giftComboFlyId = 0;

  bool get giftComboActive => giftComboGift != null && giftComboCount > 0;
  int get giftComboTapCost =>
      (giftComboGift?.price ?? 0) *
      giftComboQuantity *
      giftComboRecipients.length;

  void _armGiftComboTimer() {
    _giftComboTimer?.cancel();
    _giftComboTimer = Timer(const Duration(seconds: 6), endGiftCombo);
  }

  void _addGiftComboFlies() {
    final gift = giftComboGift;
    if (gift == null) return;
    for (final r in giftComboRecipients) {
      final seat = roomMembers
          .where((m) => m.uid == r.uid)
          .map((m) => m.seatIndex)
          .firstOrNull;
      giftComboFlies.add(
        GiftComboFly(
          id: ++_giftComboFlyId,
          gift: gift,
          senderSeat: micIndex,
          recipientSeat: seat ?? -1,
        ),
      );
    }
    if (giftComboFlies.length > 24) {
      giftComboFlies.removeRange(0, giftComboFlies.length - 24);
    }
  }

  void removeGiftComboFly(int id) {
    giftComboFlies.removeWhere((f) => f.id == id);
  }

  void _showGiftComboMilestone() {
    final c = giftComboCount;
    if (!(c == 10 ||
        c == 20 ||
        c == 30 ||
        c == 50 ||
        (c > 50 && c % 50 == 0))) {
      return;
    }
    giftComboMilestone = c;
    _giftComboMilestoneTimer?.cancel();
    _giftComboMilestoneTimer = Timer(const Duration(milliseconds: 1100), () {
      giftComboMilestone = null;
      notifyListeners();
    });
  }

  void _showGiftComboNotice(String text) {
    giftComboNotice = text;
    _giftComboNoticeTimer?.cancel();
    _giftComboNoticeTimer = Timer(const Duration(seconds: 3), () {
      giftComboNotice = null;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Start (or restart) the combo from a fresh Send in the room.
  void startGiftCombo(
    List<({String uid, String name})> recipients, {
    required GiftModel gift,
    required int quantity,
  }) {
    giftComboGift = gift;
    giftComboRecipients = List.of(recipients);
    giftComboQuantity = quantity;
    giftComboCount = 1;
    giftComboTotalCoins = gift.price * quantity * recipients.length;
    giftComboMilestone = null;
    _giftComboReservedCoins += giftComboTotalCoins;
    _addGiftComboFlies();
    _armGiftComboTimer();
    notifyListeners();
  }

  void endGiftCombo() {
    if (!giftComboActive && giftComboFlies.isEmpty) return;
    _giftComboTimer?.cancel();
    giftComboGift = null;
    giftComboRecipients = const [];
    giftComboCount = 0;
    giftComboTotalCoins = 0;
    giftComboMilestone = null;
    notifyListeners();
  }

  /// One Combo tap: same gift, same people, sent instantly without
  /// reopening the panel. Returns an English error when the combo
  /// cannot continue (balance checked on every tap, counting coins
  /// already reserved by taps still in flight).
  String? tapGiftCombo() {
    if (!giftComboActive) return null;
    final quotaBlockedUntil = _giftQuotaBlockedUntil;
    if (quotaBlockedUntil != null &&
        DateTime.now().isBefore(quotaBlockedUntil)) {
      endGiftCombo();
      return 'Gifts are unavailable right now. Today’s service limit '
          'has been reached. Please try again later.';
    }
    final cost = giftComboTapCost;
    final available = coins - _giftComboReservedCoins;
    if (cost > available) {
      final need = cost - (available < 0 ? 0 : available);
      endGiftCombo();
      return 'Not enough coins for the combo. '
          'You need ${formatNumber(need)} more.';
    }
    // Keep the panel selection on the combo gift so the repeat
    // send uses exactly it, whatever was selected since.
    final index = gifts.indexWhere((g) => g.id == giftComboGift!.id);
    if (index < 0) {
      endGiftCombo();
      return 'This gift is not available right now.';
    }
    selectedGiftIndex = index;
    giftQuantity = giftComboQuantity;
    giftComboCount++;
    giftComboTotalCoins += cost;
    _giftComboReservedCoins += cost;
    _addGiftComboFlies();
    _showGiftComboMilestone();
    _armGiftComboTimer();
    notifyListeners();
    final targets = List.of(giftComboRecipients);
    unawaited(
      sendGiftToMultiple(targets, startCombo: false)
          .then((_) {})
          .catchError((Object error) {
            // Failed tap must not keep counting: roll the combo
            // count/total back so xN only shows gifts that landed.
            if (giftComboActive && giftComboCount > 1) {
              giftComboCount--;
              giftComboTotalCoins -= cost;
              if (giftComboTotalCoins < 0) giftComboTotalCoins = 0;
              notifyListeners();
            }
            _showGiftComboNotice(
              friendlyErrorText('Gift could not be sent', error),
            );
          })
          .whenComplete(() {
            _giftComboReservedCoins -= cost;
            if (_giftComboReservedCoins < 0) _giftComboReservedCoins = 0;
          }),
    );
    return null;
  }

  // After a resource-exhausted gift failure the Spark daily quota
  // is gone; retrying (combo taps) only burns more reads and can
  // never succeed until the quota resets. Block gift sends locally
  // for a while instead of hammering Firestore.
  DateTime? _giftQuotaBlockedUntil;
  DateTime? _giftPresenceAt;
  String _giftPresenceRoomId = '';
  int _giftPresenceSeat = -2;
  bool _giftPresenceMuted = true;

  /// When this user entered the current room. Room chat before this
  /// moment is not shown to them (leave + re-enter = empty chat).
  DateTime? get roomChatSessionStart => _roomChatSessionStart;
  String pkStatus = 'idle';
  String pkAuid = '';
  String pkAName = '';
  String pkBuid = '';
  String pkBName = '';
  DateTime? pkStartedAt;
  DateTime? pkEndsAt;
  bool _pkEndWritten = false;

  int get mySeatRequestIndex => seatRequestByUid[authUid] ?? -1;
  int get mySeatInviteIndex => seatInviteByUid[authUid] ?? -1;
  List<RoomMember> get seatRequests => roomMembers
      .where(
        (member) =>
            (seatRequestByUid[member.uid] ?? -1) >= 0 && member.seatIndex < 0,
      )
      .toList();
  List<ChatMessage> get giftMessages =>
      roomChat.where((message) => message.isGift).toList();
  ChatMessage? get latestGiftMessage =>
      giftMessages.isEmpty ? null : giftMessages.last;

  /// Latest gift for one seated user in this room session, for the
  /// sending badge under that user's seat. Matches by recipient uid,
  /// with a name fallback for gift lines written before recipientUid
  /// existed. There is no time expiry: the badge stays while this
  /// user remains in the room. Gifts from before this session never
  /// count, so leaving and re-entering shows no old sending until a
  /// new gift is sent.
  ChatMessage? recentGiftFor(String uid, String name) {
    final optimistic = _optimisticSeatGifts[uid];
    if (optimistic != null) return optimistic;
    final session =
        _sessionSeatGifts[uid] ??
        (name.isEmpty ? null : _sessionSeatGifts['name:$name']);
    if (session != null) return session;
    final from = _roomChatSessionStart;
    for (final m in giftMessages.reversed) {
      final mine = m.recipientUid.isNotEmpty
          ? m.recipientUid == uid
          : name.isNotEmpty && m.recipientName == name;
      if (!mine) continue;
      // Entry-baseline lines are previous chat, even if clock skew
      // puts their timestamp after this session started.
      final baseline = _roomChatBaselineIds;
      if (baseline != null &&
          baseline.contains(m.id) &&
          !_localSentRoomMessageIds.contains(m.id)) {
        continue;
      }
      final at = m.createdAt;
      if (from != null && at != null && at.isBefore(from)) continue;
      rememberSessionSeatGifts([m], showPopup: false);
      return m;
    }
    return null;
  }

  /// Coins in one gift line: "(600 coins)" in the text, else the
  /// catalog price times quantity for lines without the amount.
  static int giftCoinsOf(ChatMessage m) {
    final match = RegExp(r'\((\d+) coins\)').firstMatch(m.text.trim());
    final parsed = int.tryParse(match?.group(1) ?? '');
    if (parsed != null && parsed > 0) return parsed;
    final item = EconomyCatalog.gifts
        .where((g) => g.name.toLowerCase() == m.giftName.toLowerCase())
        .firstOrNull;
    if (item == null) return 0;
    return item.price * (m.giftQuantity > 0 ? m.giftQuantity : 1);
  }

  /// Ayome amount label under a seat: 600, 1k, 1.6k, 10k, 105.5k.
  static String formatGiftAmount(int coins) {
    if (coins < 1000) return '$coins';
    final k = coins / 1000;
    final label = k == k.roundToDouble()
        ? k.toStringAsFixed(0)
        : k.toStringAsFixed(1);
    return '${label}k';
  }

  /// Running gift total for one seated user in this room session,
  /// confirmed gifts plus this sender's in-flight gift.
  int seatGiftTotalFor(String uid, String name) {
    var total = _sessionSeatGiftTotals[uid] ?? 0;
    if (total == 0 && name.isNotEmpty) {
      total = _sessionSeatGiftTotals['name:$name'] ?? 0;
    }
    return total + (_optimisticSeatGiftAmounts[uid] ?? 0);
  }

  void _showGiftPopup(ChatMessage m) {
    giftPopupMessage = m;
    giftPopupCounter++;
    _giftPopupTimer?.cancel();
    _giftPopupTimer = Timer(const Duration(milliseconds: 2600), () {
      giftPopupMessage = null;
      notifyListeners();
    });
  }

  /// Remember confirmed gift lines from this room session so their
  /// gift total stays under the recipient's seat even after the
  /// lines scroll out of the loaded chat window. Callers pass only
  /// gifts that arrived during this session (never the entry
  /// baseline), so a previous visit's total cannot come back. Each
  /// gift adds to the seat total once and pops up in the centre.
  void rememberSessionSeatGifts(
    Iterable<ChatMessage> messages, {
    bool showPopup = true,
  }) {
    for (final m in messages) {
      if (!m.isGift) continue;
      final key = m.recipientUid.isNotEmpty
          ? m.recipientUid
          : m.recipientName.isNotEmpty
          ? 'name:${m.recipientName}'
          : '';
      if (key.isEmpty) continue;
      final coins = giftCoinsOf(m);
      final isNew = m.id.isEmpty || _countedSeatGiftIds.add(m.id);
      if (isNew && coins > 0) {
        _sessionSeatGiftTotals[key] =
            (_sessionSeatGiftTotals[key] ?? 0) + coins;
        // Own gift confirmed: its optimistic amount moves into the
        // confirmed total above instead of counting twice.
        if (m.recipientUid.isNotEmpty && (m.senderUid == authUid || m.isMe)) {
          final pending = _optimisticSeatGiftAmounts[m.recipientUid] ?? 0;
          final left = pending - coins;
          if (left > 0) {
            _optimisticSeatGiftAmounts[m.recipientUid] = left;
          } else {
            _optimisticSeatGiftAmounts.remove(m.recipientUid);
            _optimisticSeatGifts.remove(m.recipientUid);
          }
        }
        if (showPopup) _showGiftPopup(m);
      }
      final existing = _sessionSeatGifts[key];
      final at = m.createdAt;
      final existingAt = existing?.createdAt;
      if (existing != null &&
          at != null &&
          existingAt != null &&
          at.isBefore(existingAt)) {
        continue;
      }
      _sessionSeatGifts[key] = m;
    }
  }

  /// Drop every seat gift total. Called when leaving a room and
  /// when entering one, so each room visit starts with no gift
  /// total under any seat.
  void clearSeatSendingSession() {
    _optimisticSeatGifts.clear();
    _sessionSeatGifts.clear();
    _sessionSeatGiftTotals.clear();
    _countedSeatGiftIds.clear();
    _optimisticSeatGiftAmounts.clear();
    _giftPopupTimer?.cancel();
    giftPopupMessage = null;
    _giftComboTimer?.cancel();
    _giftComboMilestoneTimer?.cancel();
    giftComboGift = null;
    giftComboRecipients = const [];
    giftComboCount = 0;
    giftComboTotalCoins = 0;
    giftComboMilestone = null;
    giftComboFlies.clear();
  }

  /// Add this gift to every selected seat's total right now and
  /// pop it up in the centre, before any network await. The same
  /// gift shown again for the same seat (multi-send pre-show, then
  /// the per-recipient send) never adds twice.
  void showSeatSendingNow(
    List<({String uid, String name})> recipients, {
    required GiftModel gift,
    required int quantity,
    String? token,
  }) {
    final now = DateTime.now();
    var changed = false;
    for (final r in recipients) {
      if (r.uid.isEmpty) continue;
      // One send = one token. The multi-send pre-show and the
      // per-recipient send share it, so they never add twice,
      // while a fresh tap on Send always adds again at once.
      final id = token == null
          ? 'sending_${r.uid}_${now.microsecondsSinceEpoch}'
          : 'sending_${token}_${r.uid}';
      if (_optimisticSeatGifts[r.uid]?.id == id) continue;
      final total = gift.price * quantity;
      final message = ChatMessage(
        id: id,
        senderUid: authUid ?? '',
        sender: myProfile?.nickname ?? me.name,
        text: 'sent ${gift.name} x$quantity to ${r.name} ($total coins)',
        isGift: true,
        isMe: true,
        avatarUrl: myProfile?.avatarUrl ?? '',
        recipientUid: r.uid,
        recipientName: r.name,
        giftName: gift.name,
        giftQuantity: quantity,
        createdAt: now,
      );
      _optimisticSeatGifts[r.uid] = message;
      _optimisticSeatGiftAmounts[r.uid] =
          (_optimisticSeatGiftAmounts[r.uid] ?? 0) + total;
      _showGiftPopup(message);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Remove only the optimistic amount (a gift that failed to
  /// send). The confirmed session total stays under the seat.
  void clearSeatSending(Iterable<String> uids, {int? amountEach}) {
    var changed = false;
    for (final uid in uids) {
      final optimistic = _optimisticSeatGifts[uid];
      if (amountEach == null) {
        _optimisticSeatGifts.remove(uid);
        changed = optimistic != null || changed;
        changed = _optimisticSeatGiftAmounts.remove(uid) != null || changed;
      } else {
        // Only this send's amount comes off; another gift still in
        // flight to the same seat keeps its total.
        final left = (_optimisticSeatGiftAmounts[uid] ?? 0) - amountEach;
        if (left > 0) {
          _optimisticSeatGiftAmounts[uid] = left;
        } else {
          _optimisticSeatGiftAmounts.remove(uid);
          _optimisticSeatGifts.remove(uid);
        }
        changed = true;
      }
      if (optimistic != null && giftPopupMessage?.id == optimistic.id) {
        _giftPopupTimer?.cancel();
        giftPopupMessage = null;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// A gift that failed in the background: take its optimistic
  /// chat line, WIN banner source, popup and seat total back off
  /// the screen. Confirmed gifts are never touched.
  void rollbackOptimisticGift({
    required String key,
    required String recipientUid,
    required int amount,
  }) {
    _pendingRoomChat.removeWhere((m) => m.id == key);
    roomChat = roomChat.where((m) => m.id != key).toList();
    _optimisticGiftTotals.remove(key);
    if (_countedSeatGiftIds.remove(key) && amount > 0) {
      final left = (_sessionSeatGiftTotals[recipientUid] ?? 0) - amount;
      if (left > 0) {
        _sessionSeatGiftTotals[recipientUid] = left;
      } else {
        _sessionSeatGiftTotals.remove(recipientUid);
        _sessionSeatGifts.remove(recipientUid);
      }
    }
    if (giftPopupMessage != null &&
        (giftPopupMessage!.id == key || giftPopupMessage!.id.contains(key))) {
      _giftPopupTimer?.cancel();
      giftPopupMessage = null;
    }
    // The optimistic amount already moved into the session total
    // when the chat line was remembered, and came off above.
    clearSeatSending([recipientUid], amountEach: 0);
    notifyListeners();
  }

  bool get pkActive =>
      pkStatus == 'active' &&
      pkEndsAt != null &&
      DateTime.now().isBefore(pkEndsAt!);
  bool get pkEnded =>
      pkStatus == 'ended' ||
      (pkStatus == 'active' &&
          pkEndsAt != null &&
          !DateTime.now().isBefore(pkEndsAt!));

  static (String, int)? parseGiftText(String text) {
    final match = RegExp(
      r'^sent .+ x\d+ to (.+) \((\d+) coins\)$',
    ).firstMatch(text.trim());
    if (match == null) return null;
    return (match.group(1)!.trim(), int.parse(match.group(2)!));
  }

  int _pkScoreFor(String name) {
    var total = 0;
    for (final message in giftMessages) {
      final parsed = parseGiftText(message.text);
      if (parsed == null || parsed.$1 != name) continue;
      final at = message.createdAt;
      if (at != null && pkStartedAt != null && at.isBefore(pkStartedAt!)) {
        continue;
      }
      if (at != null && pkEndsAt != null && at.isAfter(pkEndsAt!)) continue;
      total += parsed.$2;
    }
    return total;
  }

  int get pkScoreA => _pkScoreFor(pkAName);
  int get pkScoreB => _pkScoreFor(pkBName);
  String? get pkWinnerName {
    if (!pkEnded || pkAuid.isEmpty || pkBuid.isEmpty) return null;
    if (pkScoreA == pkScoreB) return 'Draw';
    return pkScoreA > pkScoreB ? pkAName : pkBName;
  }

  String? _backendSyncUid;
  StreamSubscription<List<RoomModel>>? _roomsSub;
  StreamSubscription<Set<String>>? _followingSub;
  StreamSubscription<Set<String>>? _followersSub;
  StreamSubscription<List<String>>? _pinnedRoomsSub;
  StreamSubscription<List<String>>? _globalPinnedRoomsSub;
  StreamSubscription<List<VisitorRecord>>? _visitorsSub;
  StreamSubscription<int>? _notificationsSub;
  StreamSubscription<List<BlockedUser>>? _blockedSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _membersSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _selfMemberSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomDocSub;
  StreamSubscription<RoomMusicState?>? _roomMusicSub;
  StreamSubscription<List<MusicLibraryItem>>? _musicLibrarySub;
  StreamSubscription<WalletModel?>? _walletSub;
  StreamSubscription<List<LedgerEntry>>? _ledgerSub;
  StreamSubscription<List<InventoryItem>>? _inventorySub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _globalGiftBannerSub;
  List<GlobalGiftBanner> globalGiftBanners = [];
  StreamSubscription<List<CustomGift>>? _customGiftsSub;

  /// Live custom gifts from the Global Manager Panel. A gift
  /// confirmed in the panel appears in the room gift bar on
  /// every phone without an app update; hide/delete removes it.
  List<CustomGift> customGifts = [];
  DateTime? _lastGlobalBannerAt;

  /// Latest fresh big-gift banner for the room-top marquee.
  GlobalGiftBanner? get currentGlobalGiftBanner {
    for (final banner in globalGiftBanners) {
      if (banner.isFresh) return banner;
    }
    return null;
  }

  StreamSubscription<AdminUser?>? _adminSub;
  StreamSubscription<AppConfig>? _configSub;
  StreamSubscription<ModerationStatus>? _moderationSub;
  StreamSubscription<List<HostDayStats>>? _hostDaysSub;
  StreamSubscription<List<GiftReceipt>>? _receivedGiftsSub;
  String homeCountry = 'Hot';
  int bannerIndex = 0;
  String gameTab = 'Game center';
  int get coins => wallet?.coins ?? 0;

  /// Coins a new gift may spend: wallet balance minus combo taps
  /// still in flight (their deduction has not landed in the
  /// wallet stream yet). Checking the raw balance let a fresh
  /// multi/whole-room send start against coins a combo tap was
  /// already spending, so it half-sent and then failed on coins.
  int get availableGiftCoins {
    final available = coins - _giftComboReservedCoins;
    return available < 0 ? 0 : available;
  }

  /// Valid (settled) diamonds only: withdraw/exchange use this.
  int get beans => wallet?.beans ?? 0;

  /// Pending host diamonds waiting for monthly settlement.
  int get pendingBeans => wallet?.pendingBeans ?? 0;
  int get xp => effectiveTotalGiftSent + effectiveTotalGiftReceived;

  /// Lifetime gift Exp including gifts still in flight. The wallet
  /// stream must never erase a just-sent gift: a snapshot that
  /// lands before the transaction commits carries the OLD total,
  /// and overwriting the optimistic wallet with it made the level
  /// look like it never increased. Pending Exp is therefore kept
  /// separate and only the part not yet reflected in the wallet
  /// snapshot is added, so it can neither vanish nor double-count
  /// when the committed snapshot arrives.
  static int pendingGiftContribution({
    required int base,
    required int amount,
    required int walletTotal,
  }) {
    final missing = base + amount - walletTotal;
    if (missing <= 0) return 0;
    return missing > amount ? amount : missing;
  }

  int get effectiveTotalGiftSent {
    final walletTotal = wallet?.totalGiftSent ?? 0;
    var total = walletTotal;
    for (final pending in _optimisticGiftTotals.values) {
      total += pendingGiftContribution(
        base: pending.baseSent,
        amount: pending.amount,
        walletTotal: walletTotal,
      );
    }
    return total;
  }

  int get effectiveTotalGiftReceived {
    final walletTotal = wallet?.totalGiftReceived ?? 0;
    var total = walletTotal;
    for (final pending in _optimisticGiftTotals.values) {
      if (!pending.selfGift) continue;
      total += pendingGiftContribution(
        base: pending.baseReceived,
        amount: pending.amount,
        walletTotal: walletTotal,
      );
    }
    return total;
  }

  void _pruneReflectedGiftTotals() {
    if (wallet == null) return;
    _optimisticGiftTotals.removeWhere(
      (_, pending) =>
          pending.confirmed &&
          pendingGiftContribution(
                base: pending.baseSent,
                amount: pending.amount,
                walletTotal: wallet!.totalGiftSent,
              ) ==
              0 &&
          (!pending.selfGift ||
              pendingGiftContribution(
                    base: pending.baseReceived,
                    amount: pending.amount,
                    walletTotal: wallet!.totalGiftReceived,
                  ) ==
                  0),
    );
  }

  /// Sending (LV) level from lifetime gift coins sent, using the
  /// thresholds set in the Global Manager Panel.
  int get senderLevel =>
      appConfig.levelForCoins(receiving: false, coins: effectiveTotalGiftSent);

  /// Receiving (heart) level from lifetime gift coins received,
  /// using the panel thresholds. This is not the fans count.
  int get receiverLevel => appConfig.levelForCoins(
    receiving: true,
    coins: effectiveTotalGiftReceived,
  );

  int senderLevelForWallet(WalletModel? value) => appConfig.levelForCoins(
    receiving: false,
    coins: value?.totalGiftSent ?? 0,
  );

  int receiverLevelForWallet(WalletModel? value) => appConfig.levelForCoins(
    receiving: true,
    coins: value?.totalGiftReceived ?? 0,
  );

  /// Real activity used by both the medal gallery and the
  /// automatic earned-medal badges on the profile. One source
  /// means a medal can never be earned in the gallery but
  /// missing from the profile (or the other way round).
  MedalStats get medalStats => MedalStats(
    totalGiftSent: effectiveTotalGiftSent,
    totalGiftReceived: effectiveTotalGiftReceived,
    hostGiftCount: receivedGifts.length,
    liveSeconds:
        hostDays.fold<int>(0, (sum, day) => sum + day.liveSeconds) +
        liveSessionSeconds,
    familyJoined: (myProfile?.familyId ?? '').isNotEmpty,
    followCount: followCount,
    ownedItemCount: ownedStoreItems.length,
    dailyCheckInClaimed: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty,
    // Live Sending level from wallet totals only: the static
    // profile/wallet level fields must not earn a level medal
    // the real Exp has not reached (or hide one it has).
    level: senderLevel,
    beans: beans,
  );

  List<MedalStatus> get medalStatuses => MedalCatalog.statuses(medalStats);

  List<MedalStatus> get earnedMedals => MedalCatalog.earned(medalStats);

  /// Earned medals for another user from their live wallet and
  /// public profile fields. Activity that is only stored for
  /// the signed-in user is never guessed for somebody else.
  List<MedalStatus> earnedMedalsForWallet(
    WalletModel? value, {
    bool familyJoined = false,
  }) => MedalCatalog.earned(
    MedalStats(
      totalGiftSent: value?.totalGiftSent ?? 0,
      totalGiftReceived: value?.totalGiftReceived ?? 0,
      familyJoined: familyJoined,
      dailyCheckInClaimed: (value?.lastDailyCheckInDate ?? '').isNotEmpty,
      level: senderLevelForWallet(value),
      beans: value?.beans ?? 0,
    ),
  );
  int _tierFor(String prefix, int max) {
    var best = 0;
    for (final item in inventoryItems) {
      if (!item.isActive) continue;
      final m = RegExp('^$prefix-(\\d)\$').firstMatch(item.itemId);
      if (m != null) {
        final t = int.parse(m.group(1)!);
        if (t <= max && t > best) best = t;
      }
    }
    return best;
  }

  // Display tier: inventory purchase OR panel-granted profile tier,
  // whichever is higher, so VIP/SVIP frame/tag/badge/cards show
  // everywhere even when the panel granted it.
  int get vipTier {
    final inv = _tierFor('vip', 8);
    final prof = (myProfile?.vipTier ?? 0).clamp(0, 8);
    return inv > prof ? inv : prof;
  }

  int _syncedVipTier = -1;
  int _syncedSvipTier = -1;
  void _syncVipTier() {
    // Never downgrade a panel grant: profile tier may be higher
    // than inventory (panel grant), and writing the inventory
    // tier back used to erase it from the Me VIP/SVIP cards.
    final invTier = _tierFor('vip', 8);
    final invSTier = _tierFor('svip', 5);
    final profTier = (myProfile?.vipTier ?? 0).clamp(0, 8);
    final profSTier = (myProfile?.svipTier ?? 0).clamp(0, 5);
    final tier = invTier > profTier ? invTier : profTier;
    final sTier = invSTier > profSTier ? invSTier : profSTier;
    if (authUid == null || (tier == _syncedVipTier && sTier == _syncedSvipTier))
      return;
    _syncedVipTier = tier;
    _syncedSvipTier = sTier;
    final uid = authUid!;
    () async {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'vipTier': tier,
          'svipTier': sTier,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
      try {
        await FirebaseFirestore.instance.collection('wallets').doc(uid).update({
          'vipTier': tier,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }();
  }

  int get svipTier {
    final inv = _tierFor('svip', 5);
    final prof = (myProfile?.svipTier ?? 0).clamp(0, 5);
    return inv > prof ? inv : prof;
  }

  int get vip => svipTier;
  DateTime? get vipExpiresAt {
    DateTime? best;
    for (final item in inventoryItems) {
      if (item.isActive && item.itemId == 'svip-$svipTier')
        best = item.expiresAt;
    }
    return best;
  }

  String hostStatus = 'active';
  int get checkInDays =>
      wallet?.lastDailyCheckInDate ==
          EconomyCatalog.pktDateKey(DateTime.now().toUtc())
      ? 1
      : 0;
  bool checkedInToday = false;
  bool offline = false;
  bool notificationsOn = true;
  bool soundOn = true;
  bool animationsOn = true;
  bool showOnline = true;
  bool allowMessages = true;
  bool showVisitors = true;
  bool autoPlayVideo = true;
  bool fansListVisible = true;
  bool followListVisible = true;
  bool hideMyRoom = false;
  bool newFollowersNews = true;
  bool invisibleVisit = false;
  bool mysteriousVisitor = false;
  bool carAnimationAutoPlay = true;
  bool carAudioAutoPlay = true;
  bool giftEffectOn = true;
  bool entryEffectOn = true;
  bool luckyBagClaimed = false;
  Set<String> get ownedStoreItems => inventoryItems
      .where((item) => item.isActive)
      .map((item) => item.itemId)
      .toSet();
  final Set<int> cpInvites = {};
  String? lastExitedRoomId;
  Map<String, int> roomContributors = {};
  final Set<String> claimedCoupons = {};
  bool weeklyRankingRewardClaimed = false;
  String language = 'English';
  String homeTab = 'Popular';
  String homeCategory = 'All';
  bool homeLoading = false;
  String rankTab = 'Wealth';
  String rankPeriod = 'All time';
  String messagesTab = 'Chats';
  String followsTab = 'Following';
  String transactionFilter = 'All';
  String withdrawTab = 'Withdraw';
  int selectedPack = 1;
  int selectedPayment = 0;
  int selectedWithdrawMethod = 0;
  int giftCategoryIndex = 0;
  int? selectedGiftIndex;
  int giftQuantity = 1;
  int? giftTargetId;
  int agencyBeans = 10000;
  final List<RoomModel> myRooms = [];

  /// Gifts for the gift panel: panel OFF gifts removed and panel
  /// prices applied, plus live custom gifts (enabled only).
  List<GiftModel> get gifts => [
    ...appConfig.visibleGifts(EconomyCatalog.gifts),
    for (final gift in customGifts)
      if (gift.enabled) gift.toGift(),
  ];
  List<TransactionModel> get transactions => ledgerEntries
      .map(
        (entry) => TransactionModel(
          label: entry.label,
          amount: entry.amountCoins != 0
              ? entry.amountCoins
              : entry.amountBeans,
          date: entry.createdAt == null
              ? 'Just now'
              : '${entry.createdAt!.day}/${entry.createdAt!.month}/${entry.createdAt!.year}',
          type: entry.type,
        ),
      )
      .toList();
  List<MissionModel> get missions => [
    MissionModel(
      title: 'Send gifts',
      progress: effectiveTotalGiftSent,
      target: 100,
      reward: 0,
    ),
    MissionModel(
      title: 'Receive gifts',
      progress: effectiveTotalGiftReceived,
      target: 100,
      reward: 0,
    ),
    MissionModel(
      title: 'Live time (minutes)',
      progress: hostDays.fold<int>(0, (sum, d) => sum + d.liveSeconds) ~/ 60,
      target: 60,
      reward: 0,
    ),
    MissionModel(
      title: 'Follow people',
      progress: followCount,
      target: 5,
      reward: 0,
    ),
  ];
  final Set<int> following = {};
  final Set<String> blockedUids = {};
  int unreadNotifications = 0;
  final Set<String> unlockedRooms = {};
  RoomModel? currentRoom;
  List<AppUser?> seats = List.filled(15, null);
  List<bool> seatLocked = List.filled(15, false);
  int micIndex = -1;
  bool muted = true;
  bool roomLocked = false;
  int roomBg = 6;
  String announcement = '';
  int boxSeconds = 45;
  int extraOnline = 0;
  List<ChatMessage> roomChat = [];
  bool inRoom = false;
  bool roomMinimised = false;
  RoomMusicState? roomMusic;
  bool roomMusicLoading = false;
  double? roomMusicUploadProgress;
  bool _localMusicPreview = false;
  String? roomMusicError;
  double roomMusicVolume = 0.8;
  List<MusicLibraryItem> musicLibrary = [];
  String? musicLibraryError;
  bool get isRoomMusicOwner =>
      roomMusic != null && roomMusic!.ownerUid == authUid;
  bool get canControlRoomMusic => isRoomMusicOwner || _isRoomHost;
  String? giftFlyText;
  Timer? _roomTimer;
  int _tick = 0;
  final Random _random = Random();
  AppUser userById(int id) {
    if (id == 0) return me;
    return AppUser(
      id: id,
      name: 'Mini Voice Party user',
      level: 1,
      country: 'PK',
      bio: '',
    );
  }

  List<RoomModel> get allRooms => liveRooms;

  RoomModel? roomById(String id) {
    for (final r in allRooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  String formatNumber(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String formatCompact(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  void addTransaction(String label, int amount) {}

  void setHomeTab(String tab) {
    homeTab = tab == 'Video' ? 'Popular' : tab;
    homeLoading = true;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 500), () {
      homeLoading = false;
      notifyListeners();
    });
  }

  void setHomeCategory(String cat) {
    homeCategory = cat;
    notifyListeners();
  }

  void setHomeCountry(String v) {
    homeCountry = v;
    notifyListeners();
  }

  void nextBanner() {
    bannerIndex = (bannerIndex + 1) % AppCatalog.promoBanners.length;
    notifyListeners();
  }

  void setGameTab(String v) {
    gameTab = v;
    notifyListeners();
  }

  /// Pinned rooms first, keeping the existing order inside each group.
  static List<RoomModel> sortPinnedFirst(
    List<RoomModel> rooms,
    Set<String> pinnedIds,
  ) {
    if (pinnedIds.isEmpty) return rooms;
    return [
      ...rooms.where((r) => pinnedIds.contains(r.id)),
      ...rooms.where((r) => !pinnedIds.contains(r.id)),
    ];
  }

  bool isRoomPinnedByMe(String roomId) => pinnedRoomIds.contains(roomId);

  bool isRoomGloballyPinned(String roomId) =>
      globalPinnedRoomIds.contains(roomId);

  /// True when the room is pinned for this account, either by the
  /// account itself or globally by the Global Manager.
  bool isRoomPinned(String roomId) =>
      isRoomPinnedByMe(roomId) || isRoomGloballyPinned(roomId);

  /// Globally pinned rooms first (most recently pinned first),
  /// then this account's own pinned rooms, then the rest in their
  /// existing order.
  List<RoomModel> pinnedFirst(List<RoomModel> rooms) {
    if (pinnedRoomIds.isEmpty && globalPinnedRoomIds.isEmpty) return rooms;
    final global = <RoomModel>[];
    final personal = <RoomModel>[];
    final rest = <RoomModel>[];
    for (final room in rooms) {
      if (globalPinnedRoomIds.contains(room.id)) {
        global.add(room);
      } else if (pinnedRoomIds.contains(room.id)) {
        personal.add(room);
      } else {
        rest.add(room);
      }
    }
    List<RoomModel> byPinOrder(List<RoomModel> group, List<String> order) {
      int rank(RoomModel room) {
        final index = order.indexOf(room.id);
        return index < 0 ? order.length : index;
      }

      final indexed = group.asMap().entries.toList()
        ..sort((a, b) {
          final byRank = rank(a.value).compareTo(rank(b.value));
          return byRank != 0 ? byRank : a.key.compareTo(b.key);
        });
      return indexed.map((e) => e.value).toList();
    }

    return [
      ...byPinOrder(global, globalPinnedRoomOrder),
      ...byPinOrder(personal, pinnedRoomOrder),
      ...rest,
    ];
  }

  /// Pin/unpin a room. A normal account pins only for itself.
  /// The Global Manager pins for everyone: the room goes on top
  /// of every account's home list, and unpinning removes it for
  /// everyone. Returns true when the room is pinned after the
  /// toggle (globally for the Global Manager, personally for
  /// everyone else).
  Future<bool> togglePinRoom(String roomId) async {
    final uid = authUid;
    if (uid == null || uid.isEmpty || roomId.isEmpty) {
      throw StateError('Sign in to pin a room.');
    }
    if (isGlobalManager) return _toggleGlobalPinRoom(uid, roomId);
    final pinning = !pinnedRoomIds.contains(roomId);
    // Optimistic: the room jumps to the top of Home at once; roll back
    // if Firestore rejects the save.
    if (pinning) {
      pinnedRoomIds.add(roomId);
      pinnedRoomOrder.remove(roomId);
      pinnedRoomOrder.insert(0, roomId);
    } else {
      pinnedRoomIds.remove(roomId);
      pinnedRoomOrder.remove(roomId);
    }
    notifyListeners();
    try {
      if (pinning) {
        await socialService.pinRoom(uid, roomId);
      } else {
        await socialService.unpinRoom(uid, roomId);
      }
    } catch (_) {
      if (pinning) {
        pinnedRoomIds.remove(roomId);
        pinnedRoomOrder.remove(roomId);
      } else {
        pinnedRoomIds.add(roomId);
        pinnedRoomOrder.insert(0, roomId);
      }
      notifyListeners();
      rethrow;
    }
    return pinning;
  }

  Future<bool> _toggleGlobalPinRoom(String uid, String roomId) async {
    final pinning = !globalPinnedRoomIds.contains(roomId);
    final hadPersonalPin = pinnedRoomIds.contains(roomId);
    // Optimistic, same as a personal pin. A personal pin left over
    // from before the Global Manager role is cleared too, so the
    // global pin/unpin is the one clear state for this room.
    if (pinning) {
      globalPinnedRoomIds.add(roomId);
      globalPinnedRoomOrder.remove(roomId);
      globalPinnedRoomOrder.insert(0, roomId);
    } else {
      globalPinnedRoomIds.remove(roomId);
      globalPinnedRoomOrder.remove(roomId);
    }
    pinnedRoomIds.remove(roomId);
    pinnedRoomOrder.remove(roomId);
    notifyListeners();
    try {
      if (pinning) {
        await socialService.pinRoomGlobally(uid, roomId);
      } else {
        await socialService.unpinRoomGlobally(roomId);
      }
      if (hadPersonalPin) await socialService.unpinRoom(uid, roomId);
    } catch (_) {
      if (pinning) {
        globalPinnedRoomIds.remove(roomId);
        globalPinnedRoomOrder.remove(roomId);
      } else {
        globalPinnedRoomIds.add(roomId);
        globalPinnedRoomOrder.insert(0, roomId);
      }
      if (hadPersonalPin) {
        pinnedRoomIds.add(roomId);
        pinnedRoomOrder.insert(0, roomId);
      }
      notifyListeners();
      rethrow;
    }
    return pinning;
  }

  List<RoomModel> homeRoomList() {
    var all = allRooms;
    if (homeCountry == 'Hot') return pinnedFirst(all);
    final code =
        {
          'Pakistan': 'PK',
          'UAE': 'AE',
          'Saudi Arabia': 'SA',
          'Afghanistan': 'AF',
          'India': 'IN',
          'USA': 'US',
          'UK': 'UK',
          'Turkey': 'TR',
          'Bangladesh': 'BD',
        }[homeCountry] ??
        '';
    // A pinned room always stays on top of the home list, even when a
    // country chip is selected; the rest follow the country filter.
    final pinned = pinnedFirst(all.where((r) => isRoomPinned(r.id)).toList());
    final rest = all.where((r) => r.country == code && !isRoomPinned(r.id));
    return [...pinned, ...rest];
  }

  /// Rooms for the selected Home tab. Pinned rooms always stay on top,
  /// including on the My tab even when the host is not followed.
  List<RoomModel> homeTabRooms() {
    final all = homeRoomList();
    if (homeTab != 'My') return all;
    return all
        .where(
          (r) =>
              isRoomPinned(r.id) ||
              r.hostUid == authUid ||
              followingUids.contains(r.hostUid),
        )
        .toList();
  }

  void setRankTab(String v) {
    rankTab = v;
    notifyListeners();
  }

  void setRankPeriod(String v) {
    rankPeriod = v;
    notifyListeners();
  }

  void setMessagesTab(String v) {
    messagesTab = v;
    notifyListeners();
  }

  void setFollowsTab(String v) {
    followsTab = v;
    notifyListeners();
  }

  void setTransactionFilter(String v) {
    transactionFilter = v;
    notifyListeners();
  }

  void setWithdrawTab(String v) {
    withdrawTab = v;
    notifyListeners();
  }

  void setLanguage(String v) {
    language = AppStrings.supported.contains(v) ? v : 'English';
    AppStrings.setLanguage(language);
    notifyListeners();
    persistSettings();
  }

  Map<String, dynamic> settingsMap() => {
    'language': language,
    'notificationsOn': notificationsOn,
    'soundOn': soundOn,
    'animationsOn': animationsOn,
    'showOnline': showOnline,
    'allowMessages': allowMessages,
    'showVisitors': showVisitors,
    'autoPlayVideo': autoPlayVideo,
    'giftEffectOn': giftEffectOn,
    'entryEffectOn': entryEffectOn,
    'fansListVisible': fansListVisible,
    'followListVisible': followListVisible,
    'hideMyRoom': hideMyRoom,
    'newFollowersNews': newFollowersNews,
    'invisibleVisit': invisibleVisit,
    'mysteriousVisitor': mysteriousVisitor,
    'carAnimationAutoPlay': carAnimationAutoPlay,
    'carAudioAutoPlay': carAudioAutoPlay,
  };

  void applySettings(Map<String, dynamic> s) {
    bool b(String k, bool d) => s[k] is bool ? s[k] as bool : d;
    if (s['language'] is String) {
      language = AppStrings.supported.contains(s['language'])
          ? s['language'] as String
          : 'English';
      AppStrings.setLanguage(language);
    }
    notificationsOn = b('notificationsOn', notificationsOn);
    soundOn = b('soundOn', soundOn);
    animationsOn = b('animationsOn', animationsOn);
    DecorationAnimations.enabled = animationsOn;
    showOnline = b('showOnline', showOnline);
    allowMessages = b('allowMessages', allowMessages);
    showVisitors = b('showVisitors', showVisitors);
    autoPlayVideo = b('autoPlayVideo', autoPlayVideo);
    giftEffectOn = b('giftEffectOn', giftEffectOn);
    entryEffectOn = b('entryEffectOn', entryEffectOn);
    fansListVisible = b('fansListVisible', fansListVisible);
    followListVisible = b('followListVisible', followListVisible);
    hideMyRoom = b('hideMyRoom', hideMyRoom);
    newFollowersNews = b('newFollowersNews', newFollowersNews);
    invisibleVisit = b('invisibleVisit', invisibleVisit);
    mysteriousVisitor = b('mysteriousVisitor', mysteriousVisitor);
    carAnimationAutoPlay = b('carAnimationAutoPlay', carAnimationAutoPlay);
    carAudioAutoPlay = b('carAudioAutoPlay', carAudioAutoPlay);
  }

  /// Real persistence: settings live on the signed-in user's Firestore
  /// profile document, so they survive reinstall / new device.
  Future<void> persistSettings() async {
    final uid = authUid;
    if (uid == null || uid.isEmpty || Firebase.apps.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'settings': settingsMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Offline / rules not yet published: keep local value, next change retries.
    }
  }

  void setAgencyBeans(int v) {
    agencyBeans = v;
    notifyListeners();
  }

  /// Hosts who turned on Privacy -> Hide My Room. Their room is
  /// hidden from their fans (people who follow them) in the room
  /// list. Refreshed from host profiles when the room list changes.
  final Map<String, bool> _hostHidesRoom = {};
  final Map<String, DateTime> _hostHideCheckedAt = {};

  void _refreshHostHideRoom(List<RoomModel> rooms) {
    final now = DateTime.now();
    final unknown = <String>{};
    for (final room in rooms) {
      final host = room.hostUid;
      if (host.isEmpty || host == authUid) continue;
      final checked = _hostHideCheckedAt[host];
      if (checked == null ||
          now.difference(checked) > const Duration(minutes: 10)) {
        unknown.add(host);
      }
    }
    if (unknown.isEmpty) return;
    for (final host in unknown) {
      _hostHideCheckedAt[host] = now;
    }
    socialService
        .profilesByIds(unknown.take(50).toList())
        .then((profiles) {
          var changed = false;
          for (final profile in profiles) {
            final hides = profile.settings['hideMyRoom'] == true;
            if (_hostHidesRoom[profile.uid] != hides) {
              _hostHidesRoom[profile.uid] = hides;
              changed = true;
            }
          }
          if (changed) notifyListeners();
        })
        .catchError((_) {});
  }

  List<RoomModel> filteredRooms() {
    return pinnedFirst(
      allRooms.where((r) {
        if (r.hostUid.isNotEmpty &&
            r.hostUid != authUid &&
            followingUids.contains(r.hostUid) &&
            _hostHidesRoom[r.hostUid] == true) {
          return false;
        }
        if (homeCategory != 'All' && r.category != homeCategory) return false;
        if (homeTab == 'Following' && !followingUids.contains(r.hostUid))
          return false;
        if (homeTab == 'New' && r.online >= 700) return false;
        return true;
      }).toList(),
    );
  }

  void startBackendSync() {
    if (authUid == null || myProfile == null || Firebase.apps.isEmpty) return;
    // Already syncing this account: every stream below is live, so
    // restarting them (pull-to-refresh, re-login callback) only
    // re-reads hundreds of documents and burns the Spark daily
    // quota. That quota running out is what made gifts fail with
    // resource-exhausted ("service is busy"). Restart only for a
    // different account or after a rooms load error.
    if (_backendSyncUid == authUid && roomsError == null) return;
    _backendSyncUid = authUid;
    _roomsSub?.cancel();
    _followingSub?.cancel();
    _followersSub?.cancel();
    _pinnedRoomsSub?.cancel();
    _globalPinnedRoomsSub?.cancel();
    _visitorsSub?.cancel();
    _notificationsSub?.cancel();
    _blockedSub?.cancel();
    _musicLibrarySub?.cancel();
    roomsLoading = true;
    roomsError = null;
    _roomsSub = roomService.roomsStream().listen(
      (rooms) {
        liveRooms = rooms;
        _refreshHostHideRoom(rooms);
        roomsLoading = false;
        roomsError = null;
        if (currentRoom != null) {
          for (final room in rooms) {
            if (room.id == currentRoom!.id) currentRoom = room;
          }
        }
        notifyListeners();
      },
      onError: (Object error) {
        roomsLoading = false;
        roomsError =
            'Rooms could not load. Please check your internet connection and try again.';
        backendError = roomsError;
        notifyListeners();
      },
    );
    _followingSub = socialService
        .followingIdsStream(authUid!)
        .listen(
          (ids) {
            followingUids
              ..clear()
              ..addAll(ids);
            followCount = ids.length;
            friendsCount = followingUids.intersection(followerUids).length;
            notifyListeners();
          },
          onError: (Object error) {
            backendError = 'Following list could not load.';
            notifyListeners();
          },
        );
    _followersSub = socialService
        .followerIdsStream(authUid!)
        .listen(
          (ids) {
            followerUids
              ..clear()
              ..addAll(ids);
            fansCount = ids.length;
            friendsCount = followingUids.intersection(followerUids).length;
            notifyListeners();
          },
          onError: (Object error) {
            backendError = 'Followers list could not load.';
            notifyListeners();
          },
        );
    _pinnedRoomsSub = socialService
        .pinnedRoomIdsStream(authUid!)
        .listen(
          (ids) {
            pinnedRoomIds
              ..clear()
              ..addAll(ids);
            pinnedRoomOrder
              ..clear()
              ..addAll(ids);
            notifyListeners();
          },
          onError: (Object error) {
            // Pins are best-effort until the pinnedRooms rules publish.
          },
        );
    _globalPinnedRoomsSub = socialService.globalPinnedRoomIdsStream().listen(
      (ids) {
        globalPinnedRoomIds
          ..clear()
          ..addAll(ids);
        globalPinnedRoomOrder
          ..clear()
          ..addAll(ids);
        notifyListeners();
      },
      onError: (Object error) {
        // Global pins are best-effort until the globalPinnedRooms
        // rules publish.
      },
    );
    _visitorsSub = ProfileStatsService()
        .visitorsStream(authUid!)
        .listen(
          (visitors) {
            visitorsCount = visitors.length;
            final weekAgo = DateTime.now().subtract(const Duration(days: 7));
            visitorsBadge = visitors
                .where(
                  (v) => v.lastVisit != null && v.lastVisit!.isAfter(weekAgo),
                )
                .length;
            notifyListeners();
          },
          onError: (Object error) {
            // Visitors are best-effort until rules are published.
          },
        );
    _notificationsSub = phase2Service
        .unreadNotificationsStream(authUid!)
        .listen(
          (count) {
            unreadNotifications = count;
            notifyListeners();
          },
          onError: (Object error) {
            backendError = 'Notifications could not load.';
            notifyListeners();
          },
        );
    _blockedSub = phase2Service
        .blockedUsersStream(authUid!)
        .listen(
          (users) {
            blockedUids
              ..clear()
              ..addAll(users.map((user) => user.uid));
            notifyListeners();
          },
          onError: (Object error) {
            backendError = 'Blocked list could not load.';
            notifyListeners();
          },
        );
    _walletSub?.cancel();
    _ledgerSub?.cancel();
    _inventorySub?.cancel();
    ensureWalletNow().catchError((Object _) {});
    _walletSub = economyService
        .walletStream(authUid!)
        .listen(
          (value) {
            wallet = value;
            _ownWalletReady = true;
            _pruneReflectedGiftTotals();
            walletError = _walletEnsureError;
            notifyListeners();
          },
          onError: (Object error) {
            walletError = 'Wallet could not load.';
            notifyListeners();
          },
        );
    _ledgerSub = economyService
        .ledgerStream(authUid!)
        .listen(
          (entries) {
            ledgerEntries = entries;
            notifyListeners();
          },
          onError: (Object error) {
            walletError = 'Wallet history could not load.';
            notifyListeners();
          },
        );
    _inventorySub = economyService
        .inventoryStream(authUid!)
        .listen(
          (items) {
            inventoryItems = items;
            _syncVipTier();
            notifyListeners();
          },
          onError: (Object error) {
            walletError = 'Inventory could not load.';
            notifyListeners();
          },
        );
    // Live own-profile stream: a panel VIP/SVIP/tag/frame grant
    // shows on Me cards/profile at once, without app restart.
    // (Before, myProfile was only set at login.)
    _profileSub?.cancel();
    final profileUid = authUid!;
    _profileSub = FirebaseFirestore.instance
        .collection('users')
        .doc(profileUid)
        .snapshots()
        .listen(
          (snap) {
            if (authUid != profileUid || !snap.exists) return;
            final data = snap.data();
            if (data == null) return;
            final profile = UserProfile.fromMap(profileUid, data);
            final previous = myProfile;
            myProfile = profile;
            _repairGlobalManagerRole();
            // A panel tag/frame/tier removal must reach the room
            // member doc too, or other phones keep rendering the
            // removed tag from the stale member snapshot.
            final room = currentRoom;
            if (previous != null &&
                room != null &&
                room.isReal &&
                (previous.tags.join('|') != profile.tags.join('|') ||
                    previous.equippedFrameId != profile.equippedFrameId ||
                    previous.equippedSeatFrameId !=
                        profile.equippedSeatFrameId ||
                    previous.vipTier != profile.vipTier ||
                    previous.svipTier != profile.svipTier ||
                    previous.familyId != profile.familyId ||
                    previous.avatarUrl != profile.avatarUrl ||
                    previous.avatarPreset != profile.avatarPreset ||
                    previous.nickname != profile.nickname ||
                    previous.level != profile.level ||
                    previous.zomeoId != profile.zomeoId ||
                    previous.goldenId != profile.goldenId ||
                    previous.equippedMicWaveId != profile.equippedMicWaveId ||
                    previous.equippedVehicleId != profile.equippedVehicleId ||
                    previous.equippedEntryId != profile.equippedEntryId)) {
              unawaited(roomService.syncMemberDecor(room.id, profile));
            }
            me = AppUser(
              id: int.tryParse(profile.zomeoId) ?? me.id,
              uid: profile.uid,
              name: profile.nickname.isEmpty ? me.name : profile.nickname,
              level: profile.level,
              country: profile.country,
              bio: profile.bio,
              equippedFrameId: profile.equippedFrameId,
              equippedSeatFrameId: profile.equippedSeatFrameId,
              equippedMicWaveId: profile.equippedMicWaveId,
              equippedVehicleId: profile.equippedVehicleId,
              equippedEntryId: profile.equippedEntryId,
              avatarPreset: profile.avatarPreset,
              avatarUrl: profile.avatarUrl,
              vipTier: profile.vipTier.clamp(0, 8),
              svipTier: profile.svipTier.clamp(0, 5),
              goldenId: profile.goldenId,
              zomeoId: profile.zomeoId,
              tags: profile.tags,
            );
            notifyListeners();
          },
          onError: (Object error) {
            // Keep the login profile until rules allow the read.
          },
        );
    // Global big-gift banners: every room shows the marquee.
    _globalGiftBannerSub?.cancel();
    _globalGiftBannerSub = FirebaseFirestore.instance
        .collection('globalGiftBanners')
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .listen(
          (snap) {
            globalGiftBanners = [
              for (final doc in snap.docs)
                GlobalGiftBanner.fromMap(doc.id, {
                  ...doc.data(),
                  'createdAt': doc.data()['createdAt'] is Timestamp
                      ? (doc.data()['createdAt'] as Timestamp).toDate()
                      : null,
                }),
            ];
            notifyListeners();
          },
          onError: (Object error) {
            // Banner is best-effort until rules are published.
          },
        );
    _customGiftsSub?.cancel();
    _customGiftsSub = PanelContentService().customGiftsStream().listen(
      (gifts) {
        customGifts = gifts;
        notifyListeners();
      },
      onError: (Object error) {
        // Custom gifts are best-effort until rules publish.
      },
    );
    _adminSub?.cancel();
    _moderationSub?.cancel();
    _configSub?.cancel();
    _configSub = appConfigService.stream().listen(
      (config) {
        appConfig = config;
        notifyListeners();
      },
      onError: (Object error) {
        // Keep the last known settings; defaults apply until the
        // appConfig rules are published.
      },
    );
    _adminSub = phase5Service
        .adminStream(authUid!)
        .listen(
          (value) {
            adminUser = value;
            adminLoaded = true;
            _repairGlobalManagerRole();
            notifyListeners();
          },
          onError: (Object error) {
            adminUser = null;
            adminLoaded = true;
            notifyListeners();
          },
        );
    _moderationSub = phase5Service.moderationStream(authUid!).listen((value) {
      moderationStatus = value;
      if (value.isSuspended) {
        // Banned by the manager: leave the room, show the ban
        // popup (BanGate), then log out to the login screen where
        // Contact Manager stays available for the appeal.
        if (inRoom) leaveRoom(silent: true);
        banNotice = value;
        banEmail = authEmail;
        banZomeoId = myProfile?.zomeoId ?? '';
        if (_banPopupShownKey != value.banKey) {
          banPopupPending = true;
        }
      } else if (banNotice != null && banNotice!.uid == value.uid) {
        // Unbanned (or the ban expired): the notice no longer
        // applies to this account.
        banNotice = null;
        banEmail = '';
        banZomeoId = '';
        banPopupPending = false;
        _banPopupShownKey = '';
      }
      notifyListeners();
    }, onError: (Object error) {});
    _hostDaysSub?.cancel();
    _receivedGiftsSub?.cancel();
    _hostDaysSub = hostStatsService.daysStream(authUid!).listen((days) {
      hostDays = days;
      notifyListeners();
    }, onError: (Object error) {});
    _receivedGiftsSub = hostStatsService.receivedGiftsStream(authUid!).listen((
      gifts,
    ) {
      receivedGifts = gifts;
      notifyListeners();
    }, onError: (Object error) {});
    _musicLibrarySub = roomMusicService
        .watchLibrary(authUid!)
        .listen(
          (items) {
            musicLibrary = items;
            musicLibraryError = null;
            notifyListeners();
          },
          onError: (Object error) {
            musicLibraryError = 'Could not load the music library.';
            notifyListeners();
          },
        );
    if (notificationsOn) pushService.start(authUid!);
  }

  Future<void> ensureWalletNow() async {
    final profile = myProfile;
    if (profile == null) return;
    try {
      await economyService.ensureWallet(profile);
      _walletEnsureError = null;
      walletError = null;
      notifyListeners();
    } catch (error) {
      _walletEnsureError = friendlyErrorText(
        'Testing coins could not be added',
        error,
      );
      walletError = _walletEnsureError;
      notifyListeners();
      rethrow;
    }
  }

  void stopBackendSync() {
    _backendSyncUid = null;
    _roomsSub?.cancel();
    _followingSub?.cancel();
    _followersSub?.cancel();
    _pinnedRoomsSub?.cancel();
    _globalPinnedRoomsSub?.cancel();
    pinnedRoomIds.clear();
    pinnedRoomOrder.clear();
    globalPinnedRoomIds.clear();
    globalPinnedRoomOrder.clear();
    _visitorsSub?.cancel();
    _notificationsSub?.cancel();
    _blockedSub?.cancel();
    _walletSub?.cancel();
    _ledgerSub?.cancel();
    _inventorySub?.cancel();
    _profileSub?.cancel();
    _globalGiftBannerSub?.cancel();
    _customGiftsSub?.cancel();
    _adminSub?.cancel();
    _configSub?.cancel();
    _moderationSub?.cancel();
    _hostDaysSub?.cancel();
    _receivedGiftsSub?.cancel();
    _musicLibrarySub?.cancel();
    musicLibrary = [];
    _membersSub?.cancel();
    _selfMemberSub?.cancel();
    _messagesRetryTimer?.cancel();
    _messagesGeneration++;
    _membersRetryTimer?.cancel();
    _membersGeneration++;
    _roomDocRetryTimer?.cancel();
    _roomDocGeneration++;
    _selfMemberRetryTimer?.cancel();
    _selfMemberGeneration++;
    _roomMusicRetryTimer?.cancel();
    _roomMusicGeneration++;
    _messagesSub?.cancel();
    _roomDocSub?.cancel();
    _roomMusicSub?.cancel();
    _seatIntentTimer?.cancel();
    _stopPresenceHeartbeat();
    if (inRoom) leaveRoom(silent: true);
    _roomsSub = null;
    _followingSub = null;
    _followersSub = null;
    _pinnedRoomsSub = null;
    _globalPinnedRoomsSub = null;
    _visitorsSub = null;
    _notificationsSub = null;
    _blockedSub = null;
    _walletSub = null;
    _ledgerSub = null;
    _inventorySub = null;
    _adminSub = null;
    _configSub = null;
    _moderationSub = null;
    _hostDaysSub = null;
    _receivedGiftsSub = null;
    _musicLibrarySub = null;
    _membersSub = null;
    _selfMemberSub = null;
    _messagesSub = null;
    _roomDocSub = null;
    _roomMusicSub = null;
  }

  Future<void> toggleFollowUid(String targetUid) async {
    if (authUid == null || targetUid.isEmpty || targetUid == authUid) return;
    try {
      if (followingUids.contains(targetUid)) {
        await socialService.unfollow(authUid!, targetUid);
      } else {
        await socialService.follow(authUid!, targetUid, actor: myProfile);
      }
      backendError = null;
    } catch (_) {
      backendError = 'Follow update failed. Check internet and try again.';
      notifyListeners();
      rethrow;
    }
  }

  void toggleFollow(int id) {
    if (following.contains(id)) {
      following.remove(id);
      if (followCount > 0) followCount--;
    } else {
      following.add(id);
      followCount++;
      final i = missions.indexWhere((m) => m.title == 'Follow 2 hosts');
      if (i >= 0 && missions[i].progress < missions[i].target) {
        missions[i] = missions[i].copyWith(progress: missions[i].progress + 1);
      }
    }
    notifyListeners();
  }

  void enterRoom(String id) {
    final room = roomById(id);
    if (room == null) {
      backendError = 'This room is not available.';
      notifyListeners();
      return;
    }
    enterRoomModel(room);
  }

  /// Collapse repeated entrance lines from the same user inside a short
  /// window (rejoin, minimise/resume, heartbeat reconnect, parallel join
  /// calls) so chat never shows "X entered the room" three times in a row.
  static List<ChatMessage> dedupeEntrances(List<ChatMessage> messages) {
    final result = <ChatMessage>[];
    final lastEntranceAt = <String, DateTime>{};
    for (final message in messages) {
      if (message.isEntrance && message.senderUid.isNotEmpty) {
        final at = message.createdAt;
        final previous = lastEntranceAt[message.senderUid];
        if (at != null &&
            previous != null &&
            at.difference(previous).inSeconds.abs() < 120) {
          continue;
        }
        if (at != null) lastEntranceAt[message.senderUid] = at;
      }
      result.add(message);
    }
    return result;
  }

  /// Room chat visible to this user: only messages from when they
  /// entered the room onwards. Chat from before they joined (or from a
  /// previous visit after leaving and re-entering) is never shown;
  /// members who stayed in the room keep their own earlier session
  /// view. Within the session, everything before the latest clear-chat
  /// line is hidden. There is no time grace: a message sent even a
  /// moment before entering is previous chat. Clock skew is covered
  /// by the baseline ids (first server snapshot after entering) and by
  /// always showing messages this device just sent.
  static const Duration roomChatSessionGrace = Duration.zero;

  /// Backoff before re-subscribing the room chat listener after it
  /// errors (permission/presence/quota). Firestore terminates a
  /// snapshots() listener on error, so without a resubscribe the
  /// receiver silently stops getting live messages until re-entry.
  static Duration roomChatRetryDelay(int attempt, {String code = ''}) {
    if (code == 'resource-exhausted') return const Duration(minutes: 5);
    final seconds = 2 << attempt.clamp(0, 4);
    return Duration(seconds: seconds > 30 ? 30 : seconds);
  }

  /// Entry baseline for live-only chat: ids that already existed
  /// before this user entered, taken from the first server snapshot.
  /// The old baseline was EVERY id in that snapshot, so a message
  /// sent after entering but before the first snapshot landed was
  /// hidden for the whole session (receiver never saw it). Now only
  /// messages older than the entry moment are baseline. The entry
  /// moment in server time comes from this join's own entrance
  /// message (its doc id carries the phone stamp, its createdAt the
  /// server stamp), so a phone clock ahead of/behind the server
  /// does not hide new chat or replay the previous visit's chat.
  /// No entrance this join (invisible visit / already-fresh member):
  /// fall back to the phone session start.
  /// Session start translated into server time via this join's
  /// own entrance message, or null when that entrance is not in
  /// [messages] yet (its write is unawaited, so it can land after
  /// the first server snapshot; invisible/fresh rejoins write no
  /// entrance at all).
  static DateTime? roomChatEntranceAnchor(
    List<ChatMessage> messages, {
    required DateTime sessionStart,
    required String ownUid,
  }) {
    if (ownUid.isEmpty) return null;
    DateTime? anchor;
    for (final m in messages) {
      if (!m.isEntrance || m.senderUid != ownUid || m.createdAt == null) {
        continue;
      }
      final stamp = int.tryParse(m.id.split('_').last);
      if (stamp == null) continue;
      final stampAt = DateTime.fromMillisecondsSinceEpoch(stamp);
      // Only this join's entrance: stamped at/just after entering.
      if (stampAt.isBefore(sessionStart.subtract(const Duration(seconds: 2)))) {
        continue;
      }
      // Session start translated into server time.
      anchor = m.createdAt!.subtract(stampAt.difference(sessionStart));
    }
    return anchor;
  }

  static Set<String> roomChatBaselineIds(
    List<ChatMessage> messages, {
    required DateTime sessionStart,
    required String ownUid,
  }) {
    final anchor =
        roomChatEntranceAnchor(
          messages,
          sessionStart: sessionStart,
          ownUid: ownUid,
        ) ??
        sessionStart;
    return {
      for (final m in messages)
        if (m.createdAt != null && m.createdAt!.isBefore(anchor)) m.id,
    };
  }

  static List<ChatMessage> visibleRoomChat(
    List<ChatMessage> messages, {
    DateTime? sessionStart,
    Set<String>? baselineIds,
    Set<String> alwaysShowIds = const {},
  }) {
    // One copy per message id: the optimistic echo and the confirmed
    // stream copy share an id and must never render twice.
    final seenIds = <String>{};
    final unique = messages
        .where((m) => m.id.isEmpty || seenIds.add(m.id))
        .toList();
    // Chronological order by server time; a pending server timestamp
    // (just sent, createdAt still null) sorts last instead of
    // jumping to the top of the chat until it confirms. Input order
    // breaks ties so equal timestamps never shuffle between rebuilds.
    final indexed = unique.asMap().entries.toList()
      ..sort((a, b) {
        final at = a.value.createdAt;
        final bt = b.value.createdAt;
        if (at == null && bt == null) return a.key.compareTo(b.key);
        if (at == null) return 1;
        if (bt == null) return -1;
        final byTime = at.compareTo(bt);
        return byTime != 0 ? byTime : a.key.compareTo(b.key);
      });
    var ordered = dedupeEntrances([for (final e in indexed) e.value]);
    if (sessionStart != null) {
      final from = sessionStart.subtract(roomChatSessionGrace);
      ordered = ordered.where((message) {
        // Messages this device just sent always show, even when the
        // phone clock is ahead of the server timestamp.
        if (alwaysShowIds.contains(message.id)) return true;
        // Anything that was not in the entry baseline arrived
        // during this session, whatever the clocks say. Baseline
        // ids are pre-entry chat and stay hidden even when a skewed
        // phone clock makes their server time look after entry.
        if (baselineIds != null) return !baselineIds.contains(message.id);
        final at = message.createdAt;
        // Pending server timestamps (just sent) have no time yet: show.
        return at == null || !at.isBefore(from);
      }).toList();
    }
    final clearIndex = ordered.lastIndexWhere(
      (m) => m.isSystem && m.text.endsWith(' cleared the room chat'),
    );
    return clearIndex < 0 ? ordered : ordered.sublist(clearIndex);
  }

  void enterRoomModel(RoomModel room) {
    if (isSuspended) {
      backendError = suspensionMessage;
      notifyListeners();
      return;
    }
    if (currentRoom != null && currentRoom!.id == room.id) {
      roomMinimised = false;
      notifyListeners();
      return;
    }
    if (room.locked && room.isReal && room.hostUid != authUid) {
      backendError = 'Locked room: host invite is required.';
      notifyListeners();
      return;
    }
    leaveRoom(silent: true);
    _roomSession++;
    clearSeatSendingSession();
    _roomChatSessionStart = DateTime.now();
    _roomChatBaselineIds = null;
    _roomChatBaselineAnchored = false;
    _messagesRetryAttempt = 0;
    _membersRetryAttempt = 0;
    _roomDocRetryAttempt = 0;
    _selfMemberRetryAttempt = 0;
    _roomMusicRetryAttempt = 0;
    _localSentRoomMessageIds.clear();
    _pendingRoomChat.clear();
    currentRoom = room;
    seats = List.filled(room.seatCount, null);
    seatLocked = List<bool>.generate(
      room.seatCount,
      (index) => index < room.seatLocks.length && room.seatLocks[index],
    );
    micIndex = -1;
    muted = true;
    // Host mute belongs to the previous room only; carrying it
    // into a new room blocked unmute/voice grant there.
    mutedByHost = false;
    roomLocked = room.locked;
    roomBg = room.themeIndex;
    boxSeconds = 45;
    luckyBagClaimed = false;
    extraOnline = 0;
    _tick = 0;
    roomMembers = [];
    roomChatMuted = false;
    if (_kickedFromRoomId != room.id) _kickedFromRoomId = null;
    seatRequestByUid = {};
    seatInviteByUid = {};
    seatInviteFromByUid = {};
    _membersBaselineDone = false;
    _seenEntranceIds = {};
    _entranceBaselineDone = false;
    _lastEntranceQueuedAt.clear();
    _lastRawMembers = [];
    _memberSeatSince = {};
    pkStatus = 'idle';
    pkAuid = '';
    pkAName = '';
    pkBuid = '';
    pkBName = '';
    pkStartedAt = null;
    pkEndsAt = null;
    _pkEndWritten = false;
    announcement = room.announcement;
    roomMusic = null;
    roomMusicLoading = false;
    roomMusicError = null;
    roomChat = [
      ChatMessage(
        sender: '',
        text: 'Welcome to ${room.title}. Be kind and keep it clean.',
        isSystem: true,
      ),
    ];
    roomContributors = {};
    inRoom = true;
    roomMinimised = false;
    final mi = missions.indexWhere((m) => m.title == 'Join 3 rooms');
    if (mi >= 0 && missions[mi].progress < missions[mi].target) {
      missions[mi] = missions[mi].copyWith(progress: missions[mi].progress + 1);
    }
    _roomTimer?.cancel();
    _roomTimer = Timer.periodic(const Duration(seconds: 1), (_) => _roomTick());
    // Instant local entry: show own entry effect immediately on
    // entering, without waiting for the Firestore entrance round
    // trip. The remote copy of this entrance is deduped below via
    // _lastEntranceQueuedAt, so it never plays twice.
    final profile = myProfile;
    if (room.isReal &&
        profile != null &&
        !invisibleVisit &&
        (entryEffectOn || profile.equippedVehicleId.isNotEmpty)) {
      _lastEntranceQueuedAt[profile.uid] = DateTime.now();
      entranceQueue.add(
        ChatMessage(
          id: 'local-entrance-${DateTime.now().millisecondsSinceEpoch}',
          senderUid: profile.uid,
          sender: profile.nickname,
          text: '${profile.nickname} entered the room',
          isSystem: true,
          isEntrance: true,
          equippedFrameId: profile.equippedFrameId,
          equippedMicWaveId: profile.equippedMicWaveId,
          equippedVehicleId: profile.equippedVehicleId,
          equippedEntryId: profile.equippedEntryId,
          vipTier: profile.vipTier.clamp(0, 8),
          goldenId: profile.goldenId,
          senderZomeoId: profile.zomeoId,
          svipTier: profile.svipTier.clamp(0, 5),
          avatarUrl: profile.avatarUrl,
          isMe: true,
          createdAt: DateTime.now(),
        ),
      );
      entranceCounter++;
    }
    notifyListeners();
    _joinRealRoom(room);
  }

  /// Live members/seats listener with self-healing resubscribe, so
  /// seat sit/leave/move/mute from another phone shows here at once
  /// and keeps showing after a transient listener error.
  void _subscribeRoomMembers(RoomModel room, int session) {
    _membersRetryTimer?.cancel();
    final generation = ++_membersGeneration;
    _membersSub?.cancel();
    _membersSub = FirebaseFirestore.instance
        .collection('rooms')
        .doc(room.id)
        .collection('members')
        .where('online', isEqualTo: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (generation != _membersGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            _membersRetryAttempt = 0;
            if (backendError != null &&
                backendError!.startsWith('Room members could not load')) {
              backendError = null;
            }
            final members = <RoomMember>[];
            seatRequestByUid = {};
            seatInviteByUid = {};
            seatInviteFromByUid = {};
            _memberSeatSince = {};
            for (final doc in snapshot.docs) {
              final data = doc.data();
              members.add(RoomMember.fromMap(doc.id, data));
              seatRequestByUid[doc.id] =
                  (data['seatRequestIndex'] as num?)?.toInt() ?? -1;
              seatInviteByUid[doc.id] =
                  (data['seatInviteIndex'] as num?)?.toInt() ?? -1;
              seatInviteFromByUid[doc.id] =
                  data['seatInviteFromUid'] as String? ?? '';
              // Only the real seat time: heartbeat fields move
              // every 90s and made duplicate-seat winners flip.
              final seen = data['seatSinceAt'];
              _memberSeatSince[doc.id] = seen is Timestamp
                  ? seen.toDate()
                  : null;
            }
            _applyRoomMembers(room, members);
          },
          onError: (Object error) {
            if (generation != _membersGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            // Same dead-listener trap as room chat: Firestore
            // terminates this listener on error, and without a
            // resubscribe seat sit/leave/move/mute from the other
            // phone never shows here again until re-entry.
            _membersSub = null;
            final code = error is FirebaseException ? error.code : '';
            backendError = code == 'resource-exhausted'
                ? 'Room members could not be loaded. Today’s service limit has been reached. Please try again later.'
                : 'Room members could not load. Reconnecting...';
            if (code == 'permission-denied') _repairPresence();
            final delay = roomChatRetryDelay(_membersRetryAttempt, code: code);
            _membersRetryAttempt++;
            _membersRetryTimer?.cancel();
            _membersRetryTimer = Timer(delay, () {
              if (currentRoom?.id != room.id ||
                  session != _roomSession ||
                  !inRoom) {
                return;
              }
              _subscribeRoomMembers(room, session);
            });
            notifyListeners();
          },
        );
  }

  /// Live room chat listener with self-healing resubscribe. One
  /// listener per room session; a generation counter makes stale
  /// callbacks from a previous room/session harmless.
  void _subscribeRoomMessages(RoomModel room, int session) {
    _messagesRetryTimer?.cancel();
    final generation = ++_messagesGeneration;
    _messagesSub?.cancel();
    _messagesSub = FirebaseFirestore.instance
        .collection('rooms')
        .doc(room.id)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (generation != _messagesGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            _messagesRetryAttempt = 0;
            if (backendError != null &&
                backendError!.startsWith('Room chat could not load')) {
              backendError = null;
            }
            final messages = snapshot.docs.map((doc) {
              final data = doc.data();
              final created = data['createdAt'];
              return ChatMessage(
                id: doc.id,
                senderUid: data['senderUid'] as String? ?? '',
                sender:
                    data['senderName'] as String? ?? 'Mini Voice Party user',
                text: data['text'] as String? ?? '',
                isSystem:
                    data['type'] == 'system' || data['type'] == 'entrance',
                isGift: data['type'] == 'gift',
                isEntrance: data['type'] == 'entrance',
                equippedFrameId: normalizeEquippedId(data['equippedFrameId']),
                equippedMicWaveId: normalizeEquippedId(
                  data['equippedMicWaveId'],
                ),
                equippedVehicleId: normalizeEquippedId(
                  data['equippedVehicleId'],
                ),
                equippedEntryId: normalizeEquippedId(data['equippedEntryId']),
                vipTier: ((data['vipTier'] as num?)?.toInt() ?? 0).clamp(0, 8),
                svipTier: ((data['svipTier'] as num?)?.toInt() ?? 0).clamp(
                  0,
                  5,
                ),
                level: ((data['senderLevel'] as num?)?.toInt() ?? 1).clamp(
                  1,
                  100,
                ),
                // Without this the receiver only saw a photo icon
                // for every room image message.
                imageUrl: data['imageUrl'] as String? ?? '',
                avatarUrl: data['avatarUrl'] as String? ?? '',
                goldenId: data['goldenId'] == true,
                senderTags: data['senderTags'] is List
                    ? (data['senderTags'] as List).map((e) => '$e').toList()
                    : const [],
                senderZomeoId: data['senderZomeoId']?.toString() ?? '',
                recipientUid: data['recipientUid'] as String? ?? '',
                recipientName: data['recipientName'] as String? ?? '',
                giftName: data['giftName'] as String? ?? '',
                giftQuantity: ((data['giftQuantity'] as num?)?.toInt() ?? 0)
                    .clamp(0, 100000),
                giftId: data['giftId'] as String? ?? '',
                giftMediaUrl: data['giftMediaUrl'] as String? ?? '',
                giftMediaType: data['giftMediaType'] as String? ?? '',
                giftAnimation: data['giftAnimation'] as String? ?? 'none',
                replyToId: data['replyToId'] as String? ?? '',
                replyToSender: data['replyToSender'] as String? ?? '',
                replyToText: data['replyToText'] as String? ?? '',
                isMe: data['senderUid'] == authUid,
                createdAt: created is Timestamp ? created.toDate() : null,
              );
            }).toList();
            final ordered = dedupeEntrances(messages.reversed.toList());
            final entrances = messages.reversed
                .where((m) => m.isEntrance)
                .toList();
            // Baselines must come from the first server snapshot, not
            // a cache snapshot: a cache snapshot can be empty or
            // partial, and history arriving after it would then look
            // like new live chat (or replay old entrances).
            final fromServer = !snapshot.metadata.isFromCache;
            if (fromServer &&
                (_roomChatBaselineIds == null || !_roomChatBaselineAnchored)) {
              // Provisional baseline (phone clock) until this
              // join's entrance is seen: the entrance write is
              // unawaited and can miss the first snapshot, and a
              // frozen phone-clock baseline on a skewed phone hid
              // messages sent during the join window for the whole
              // session (or replayed pre-entry chat). Refine once
              // the entrance lands; live-only logic is unchanged.
              final sessionStart = _roomChatSessionStart ?? DateTime.now();
              final anchor = roomChatEntranceAnchor(
                ordered,
                sessionStart: sessionStart,
                ownUid: authUid ?? '',
              );
              if (_roomChatBaselineIds == null || anchor != null) {
                _roomChatBaselineIds = roomChatBaselineIds(
                  ordered,
                  sessionStart: sessionStart,
                  ownUid: authUid ?? '',
                );
                _roomChatBaselineAnchored = anchor != null;
                if (anchor != null && _entranceBaselineDone) {
                  // Entrances marked seen under the provisional
                  // baseline that actually arrived after entry
                  // should still play their entry effect once.
                  final refined = _roomChatBaselineIds ?? const <String>{};
                  final senderById = {
                    for (final e in entrances) e.id: e.senderUid,
                  };
                  _seenEntranceIds.removeWhere(
                    (id) =>
                        !refined.contains(id) &&
                        senderById[id] != authUid &&
                        senderById.containsKey(id),
                  );
                }
              }
            }
            if (fromServer && !_entranceBaselineDone) {
              _entranceBaselineDone = true;
              // Only entrances from before entry are already seen;
              // someone who entered after me but before this first
              // snapshot still plays. Own entrances are seen: the
              // local entry effect already played on entering.
              final baseline = _roomChatBaselineIds ?? const <String>{};
              _seenEntranceIds = {
                for (final e in entrances)
                  if (baseline.contains(e.id) || e.senderUid == authUid) e.id,
              };
            }
            for (final entrance in entrances) {
              if (!_entranceBaselineDone) break;
              if (_seenEntranceIds.contains(entrance.id)) continue;
              _seenEntranceIds.add(entrance.id);
              // Parallel join writes can land twice within seconds;
              // play once for those, but every real re-entry (later)
              // plays again.
              final queuedAt = _lastEntranceQueuedAt[entrance.senderUid];
              if (queuedAt != null &&
                  DateTime.now().difference(queuedAt).inSeconds < 5) {
                continue;
              }
              if (!entryEffectOn && entrance.equippedVehicleId.isEmpty) {
                continue;
              }
              _lastEntranceQueuedAt[entrance.senderUid] = DateTime.now();
              lastEntranceName = entrance.sender;
              lastEntranceVehicleId = entrance.equippedVehicleId;
              lastEntranceMicWaveId = entrance.equippedMicWaveId;
              lastEntranceFrameId = entrance.equippedFrameId;
              lastEntranceAvatarUrl = entrance.avatarUrl;
              lastEntranceEntryId = entrance.equippedEntryId;
              entranceQueue.add(entrance);
              entranceCounter++;
            }
            // Pending optimistic lines merge through the same
            // ordering/dedupe/clear-chat filter as confirmed chat:
            // appended raw at the end, a message sent just before a
            // host clear-chat reappeared after the clear, and a
            // confirmed copy could render beside its echo.
            final confirmedIds = ordered.map((m) => m.id).toSet();
            final stillPending = _pendingRoomChat
                .where((m) => !confirmedIds.contains(m.id))
                .toList();
            final visible = visibleRoomChat(
              [...ordered, ...stillPending],
              sessionStart: _roomChatSessionStart,
              baselineIds: _roomChatBaselineIds,
              alwaysShowIds: _localSentRoomMessageIds,
            );
            final visibleIds = visible.map((m) => m.id).toSet();
            final hasClearLine = ordered.any(
              (m) => m.isSystem && m.text.endsWith(' cleared the room chat'),
            );
            _pendingRoomChat
              ..clear()
              ..addAll(
                stillPending.where(
                  (m) => visibleIds.contains(m.id) || !hasClearLine,
                ),
              );
            // Seat sending badges persist for this session only:
            // remember gifts that arrived after entering, never
            // the entry baseline (a previous visit's sending).
            final baseline = _roomChatBaselineIds;
            rememberSessionSeatGifts(
              visible.where(
                (m) =>
                    m.isGift &&
                    (baseline == null ||
                        !baseline.contains(m.id) ||
                        _localSentRoomMessageIds.contains(m.id)),
              ),
            );
            roomChat = [
              ChatMessage(
                sender: '',
                text: 'Welcome to ${room.title}. Be kind and keep it clean.',
                isSystem: true,
              ),
              ...visible,
            ];
            final contributors = <String, int>{};
            for (final message in visible.where((m) => m.isGift)) {
              final parsed = parseGiftText(message.text);
              if (parsed == null || message.senderUid.isEmpty) continue;
              contributors[message.senderUid] =
                  (contributors[message.senderUid] ?? 0) + parsed.$2;
            }
            roomContributors = contributors;
            notifyListeners();
          },
          onError: (Object error) {
            if (generation != _messagesGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            // Firestore kills this listener on error (member doc
            // offline/missing -> permission-denied, quota, network).
            // The old code only bannered and never resubscribed, so
            // this phone stopped receiving live chat until re-entry
            // while the sender still saw their optimistic message.
            // Repair presence and resubscribe with backoff; the
            // session baseline is kept, so live-only chat and the
            // messages sent during the outage still show correctly.
            _messagesSub = null;
            final code = error is FirebaseException ? error.code : '';
            backendError = code == 'resource-exhausted'
                ? 'Room chat could not be loaded. Today’s service limit has been reached. Please try again later.'
                : 'Room chat could not load. Reconnecting...';
            if (code == 'permission-denied') _repairPresence();
            final delay = roomChatRetryDelay(_messagesRetryAttempt, code: code);
            _messagesRetryAttempt++;
            _messagesRetryTimer?.cancel();
            _messagesRetryTimer = Timer(delay, () {
              if (currentRoom?.id != room.id ||
                  session != _roomSession ||
                  !inRoom) {
                return;
              }
              _subscribeRoomMessages(room, session);
            });
            notifyListeners();
          },
        );
  }

  /// Room doc listener (seat locks, room mode, announcement, pin
  /// fields) with self-healing resubscribe.
  void _subscribeRoomDoc(RoomModel room, int session) {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(room.id);
    _roomDocRetryTimer?.cancel();
    final generation = ++_roomDocGeneration;
    _roomDocSub?.cancel();
    _roomDocSub = roomRef.snapshots().listen(
      (snapshot) {
        if (generation != _roomDocGeneration ||
            currentRoom?.id != room.id ||
            session != _roomSession) {
          return;
        }
        _roomDocRetryAttempt = 0;
        if (backendError != null &&
            backendError!.startsWith('Room details could not')) {
          backendError = null;
        }
        final data = snapshot.data();
        if (data == null) return;
        announcement = data['announcement'] as String? ?? '';
        roomLocked = data['isLocked'] as bool? ?? roomLocked;
        // Host edits (room DP, background theme/photo, title) apply
        // live for everyone already sitting in the room.
        final liveRoom = currentRoom;
        if (liveRoom != null && liveRoom.id == room.id) {
          currentRoom = liveRoom.copyWith(
            roomNumber: data['roomNumber']?.toString() ?? liveRoom.roomNumber,
            hostZomeoId:
                data['hostZomeoId']?.toString() ?? liveRoom.hostZomeoId,
            online: (data['onlineCount'] as num?)?.toInt() ?? liveRoom.online,
            coins: (data['giftCoinsTotal'] as num?)?.toInt() ?? liveRoom.coins,
            title: data['title'] as String? ?? liveRoom.title,
            themeIndex:
                (data['themeIndex'] as num?)?.toInt() ?? liveRoom.themeIndex,
            themeImageUrl:
                data['themeImageUrl'] as String? ?? liveRoom.themeImageUrl,
            coverUrl: data['coverUrl'] as String? ?? liveRoom.coverUrl,
            announcement: announcement,
            locked: roomLocked,
            roomMode: RoomModel.normalizeMode(
              data['roomMode'] ?? liveRoom.roomMode,
            ),
            micSeatCount: (data['micSeatCount'] as num?)?.toInt(),
            bossSeat: data['bossSeat'] == true,
          );
          roomBg = currentRoom!.themeIndex;
        }
        final locks = data['seatLocks'];
        final liveSeatCount = currentRoom?.seatCount ?? 15;
        if (seats.length != liveSeatCount) {
          seats = List<AppUser?>.generate(
            liveSeatCount,
            (index) => index < seats.length ? seats[index] : null,
          );
        }
        seatLocked = List<bool>.generate(
          liveSeatCount,
          (index) =>
              locks is List && index < locks.length && locks[index] == true,
        );
        if (micIndex >= liveSeatCount) {
          _forceLeaveSeat(
            'The room mode changed, so that mic seat was removed.',
          );
        }
        final started = data['pkStartedAt'];
        final newStarted = started is Timestamp ? started.toDate() : null;
        if (newStarted != pkStartedAt) _pkEndWritten = false;
        pkStatus = data['pkStatus'] as String? ?? 'idle';
        pkAuid = data['pkAuid'] as String? ?? '';
        pkAName = data['pkAName'] as String? ?? '';
        pkBuid = data['pkBuid'] as String? ?? '';
        pkBName = data['pkBName'] as String? ?? '';
        pkStartedAt = newStarted;
        final ends = data['pkEndsAt'];
        pkEndsAt = ends is Timestamp ? ends.toDate() : null;
        if (micIndex >= 0 &&
            micIndex < seatLocked.length &&
            seatLocked[micIndex]) {
          _forceLeaveSeat('That seat was locked by the host.');
        }
        notifyListeners();
      },
      onError: (Object error) {
        if (generation != _roomDocGeneration ||
            currentRoom?.id != room.id ||
            session != _roomSession) {
          return;
        }
        // Seat locks / room mode / pin live on this doc: a dead
        // listener meant lock and mode changes from the other
        // phone never showed here again. Resubscribe with backoff.
        _roomDocSub = null;
        final code = error is FirebaseException ? error.code : '';
        backendError = code == 'resource-exhausted'
            ? 'Room details could not be loaded. Today’s service limit has been reached. Please try again later.'
            : 'Room details could not load. Reconnecting...';
        if (code == 'permission-denied') _repairPresence();
        final delay = roomChatRetryDelay(_roomDocRetryAttempt, code: code);
        _roomDocRetryAttempt++;
        _roomDocRetryTimer?.cancel();
        _roomDocRetryTimer = Timer(delay, () {
          if (currentRoom?.id != room.id ||
              session != _roomSession ||
              !inRoom) {
            return;
          }
          _subscribeRoomDoc(room, session);
        });
        notifyListeners();
      },
    );
  }

  /// Room music listener with self-healing resubscribe.
  void _subscribeRoomMusic(RoomModel room, int session) {
    _roomMusicRetryTimer?.cancel();
    final generation = ++_roomMusicGeneration;
    _roomMusicSub?.cancel();
    _roomMusicSub = roomMusicService
        .watch(room.id)
        .listen(
          (music) async {
            if (generation != _roomMusicGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            _roomMusicRetryAttempt = 0;
            roomMusic = music;
            roomMusicError = null;
            notifyListeners();
            // While a song uploads, the owner already hears it locally;
            // a null broadcast must not stop that preview.
            if (music == null && _localMusicPreview) return;
            try {
              await roomMusicService.setVolume(roomMusicVolume);
              await roomMusicService.sync(music);
              // Music uses Android's media stream; re-assert the
              // LiveKit communication session/route so voice is
              // not left silent behind the song.
              unawaited(voiceService.refreshAudioRoute());
            } catch (_) {
              if (currentRoom?.id != room.id || session != _roomSession) {
                return;
              }
              roomMusicError =
                  'Could not play the music. Check your internet connection and try again.';
              notifyListeners();
            }
          },
          onError: (Object error) {
            if (generation != _roomMusicGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            // Song bar must recover on its own after a listener
            // error, not stay dead until re-entry.
            _roomMusicSub = null;
            roomMusicError = 'Could not load the room music. Reconnecting...';
            final code = error is FirebaseException ? error.code : '';
            if (code == 'permission-denied') _repairPresence();
            final delay = roomChatRetryDelay(
              _roomMusicRetryAttempt,
              code: code,
            );
            _roomMusicRetryAttempt++;
            _roomMusicRetryTimer?.cancel();
            _roomMusicRetryTimer = Timer(delay, () {
              if (currentRoom?.id != room.id ||
                  session != _roomSession ||
                  !inRoom) {
                return;
              }
              _subscribeRoomMusic(room, session);
            });
            notifyListeners();
          },
        );
  }

  /// Own member doc listener (chat mute, kick) with self-healing
  /// resubscribe.
  void _subscribeSelfMember(RoomModel room, int session) {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(room.id);
    _selfMemberRetryTimer?.cancel();
    final generation = ++_selfMemberGeneration;
    _selfMemberSub?.cancel();
    _selfMemberSub = roomRef
        .collection('members')
        .doc(authUid)
        .snapshots()
        .listen(
          (snapshot) {
            if (generation != _selfMemberGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            _selfMemberRetryAttempt = 0;
            final data = snapshot.data();
            if (data == null) return;
            roomChatMuted = data['chatMuted'] == true;
            if (data['online'] == false) {
              // A moderator kicked us: presence repair must not pull
              // us straight back in. Check the kick block, then leave.
              () async {
                try {
                  final kicked = await roomRef
                      .collection('kickedUsers')
                      .doc(authUid)
                      .get();
                  final until = kicked.data()?['kickedUntil'];
                  if (until is Timestamp &&
                      until.toDate().isAfter(DateTime.now()) &&
                      currentRoom?.id == room.id &&
                      session == _roomSession) {
                    _kickedFromRoomId = room.id;
                    final message = RoomModeration.kickBlockMessage(
                      until.toDate(),
                    );
                    await leaveRoom(silent: true);
                    backendError = message;
                    notifyListeners();
                  }
                } catch (_) {}
              }();
            }
          },
          onError: (Object error) {
            if (generation != _selfMemberGeneration ||
                currentRoom?.id != room.id ||
                session != _roomSession) {
              return;
            }
            // Chat-mute/kick state lives here: never leave this
            // listener dead after an error.
            _selfMemberSub = null;
            final code = error is FirebaseException ? error.code : '';
            if (code == 'permission-denied') _repairPresence();
            final delay = roomChatRetryDelay(
              _selfMemberRetryAttempt,
              code: code,
            );
            _selfMemberRetryAttempt++;
            _selfMemberRetryTimer?.cancel();
            _selfMemberRetryTimer = Timer(delay, () {
              if (currentRoom?.id != room.id ||
                  session != _roomSession ||
                  !inRoom) {
                return;
              }
              _subscribeSelfMember(room, session);
            });
          },
        );
  }

  Future<void> _joinRealRoom(RoomModel room) async {
    if (!room.isReal || myProfile == null || Firebase.apps.isEmpty) return;
    final session = _roomSession;
    RoomJoinException? transientJoinError;
    try {
      try {
        await roomService.joinRoom(room, myProfile!);
      } on RoomJoinException catch (error) {
        // Transient contention/network blip: the user is already in
        // the room locally, so keep going (voice, heartbeat, member
        // and chat subscriptions, auto-seat) and retry the join in
        // the background instead of leaving a stale "Could not join"
        // banner over the seats with no live room data.
        if (!error.isTransient || error.isKickBlock) rethrow;
        transientJoinError = error;
      }
      if (_kickedFromRoomId == room.id) _kickedFromRoomId = null;
      if (room.roomNumber.isEmpty && room.hostUid == authUid) {
        try {
          final fixed = await roomService.backfillRoomNumberIfHost(
            room,
            myProfile!,
          );
          if (currentRoom?.id == room.id && fixed.roomNumber.isNotEmpty) {
            currentRoom = fixed;
          }
        } catch (_) {}
      }
      // Start voice before member subscription and personal-room
      // auto-seat, but do not await it: LiveKit join/token fetch
      // can take longer than any sane timeout, and the old 8s
      // time-box let join continue while login was still in flight,
      // racing seat/unmute updates against a half-started engine.
      // HybridVoiceService stores seat/member state and replays it
      // to the engine once it is actually up, so fire-and-forget is
      // safe and members/chat subscriptions are never blocked.
      unawaited(
        voiceService.start(room.id, authUid!).catchError((Object _) {}),
      );
      if (currentRoom?.id == room.id && session == _roomSession) {
        _startPresenceHeartbeat(room.id, authUid!);
        // Host entering their own personal room sits on seat 1 (muted),
        // so live time accrues in Host Center while they are live.
        if (RoomService.isPersonalRoom(room.id, authUid!) &&
            micIndex < 0 &&
            seats.isNotEmpty &&
            seats[0] == null &&
            !seatLocked[0]) {
          takeSeat(0);
        }
      }
      if (currentRoom?.id != room.id || session != _roomSession) {
        if (currentRoom?.id != room.id) {
          await roomService.leaveRoom(room.id, authUid!);
        }
        return;
      }
      // Subscribe to members/chat history before starting voice, so a
      // slow or failed voice start never blocks previous room chat from
      // loading when re-entering a room.
      _subscribeRoomDoc(room, session);
      _subscribeRoomMusic(room, session);
      _subscribeSelfMember(room, session);
      _membersSub?.cancel();
      _messagesSub?.cancel();
      _subscribeRoomMembers(room, session);
      _subscribeRoomMessages(room, session);
      if (currentRoom?.id != room.id || session != _roomSession) {
        if (voiceService.roomId == room.id && currentRoom?.id != room.id) {
          await voiceService.stop();
        }
        if (currentRoom?.id != room.id) {
          await roomService.leaveRoom(room.id, authUid!);
        }
        return;
      }
      if (roomMembers.isNotEmpty) {
        voiceService.updateMembers(
          roomMembers,
          localSeated: micIndex >= 0,
          localMuted: muted || mutedByHost,
          hostMuted: mutedByHost,
        );
      }
      backendError = null;
      notifyListeners();
      final pendingJoin = transientJoinError;
      if (pendingJoin != null) {
        Timer(const Duration(seconds: 2), () async {
          if (currentRoom?.id != room.id || session != _roomSession) return;
          try {
            await roomService.joinRoom(room, myProfile!);
            _clearStaleJoinError();
          } catch (_) {
            // Only banner when presence really is missing; a seated
            // online member never sees a join error.
            final selfPresent = roomMembers.any(
              (member) => member.uid == authUid && member.online,
            );
            if (!selfPresent &&
                currentRoom?.id == room.id &&
                session == _roomSession) {
              backendError = pendingJoin.message;
            }
          }
          if (!_disposed) notifyListeners();
        });
      }
    } catch (error) {
      if (error is RoomJoinException && error.isKickBlock) {
        _kickedFromRoomId = room.id;
        await leaveRoom(silent: true);
        backendError = error.message;
        notifyListeners();
        return;
      }
      backendError = friendlyErrorText('Could not join room', error);
      notifyListeners();
    }
  }

  RoomMember _copyMember(
    RoomMember member, {
    int? seatIndex,
    bool? muted,
    bool? mutedByHost,
    bool? chatMuted,
    String? equippedFrameId,
    String? equippedSeatFrameId,
    String? equippedMicWaveId,
    String? equippedVehicleId,
    String? equippedEntryId,
    String? avatarUrl,
    String? avatarPreset,
  }) {
    return RoomMember(
      uid: member.uid,
      zomeoId: member.zomeoId,
      nickname: member.nickname,
      country: member.country,
      level: member.level,
      role: member.role,
      seatIndex: seatIndex ?? member.seatIndex,
      muted: muted ?? member.muted,
      mutedByHost: mutedByHost ?? member.mutedByHost,
      chatMuted: chatMuted ?? member.chatMuted,
      online: member.online,
      equippedFrameId: equippedFrameId ?? member.equippedFrameId,
      equippedSeatFrameId: equippedSeatFrameId ?? member.equippedSeatFrameId,
      equippedMicWaveId: equippedMicWaveId ?? member.equippedMicWaveId,
      equippedVehicleId: equippedVehicleId ?? member.equippedVehicleId,
      equippedEntryId: equippedEntryId ?? member.equippedEntryId,
      vipTier: member.vipTier,
      svipTier: member.svipTier,
      goldenId: member.goldenId,
      avatarUrl: avatarUrl ?? member.avatarUrl,
      avatarPreset: avatarPreset ?? member.avatarPreset,
      lastSeenAt: member.lastSeenAt,
      seatSinceAt: member.seatSinceAt,
      reactionEmoji: member.reactionEmoji,
      reactionAt: member.reactionAt,
      speakingLevel: member.speakingLevel,
      speakingAt: member.speakingAt,
      tags: member.tags,
      familyId: member.familyId,
    );
  }

  /// Duplicate-seat losers: two members claiming one seat, the
  /// earlier seat time keeps it (uid breaks exact ties), everyone
  /// else is shown unseated on every phone the same way.
  static Set<String> duplicateSeatLosers(
    List<RoomMember> members,
    Map<String, DateTime?> seatSince,
    int seatCount,
  ) {
    final bySeat = <int, List<RoomMember>>{};
    for (final member in members) {
      if (member.seatIndex >= 0 && member.seatIndex < seatCount) {
        bySeat.putIfAbsent(member.seatIndex, () => []).add(member);
      }
    }
    final losers = <String>{};
    for (final group in bySeat.values) {
      if (group.length < 2) continue;
      group.sort((a, b) {
        final aAt = seatSince[a.uid];
        final bAt = seatSince[b.uid];
        if (aAt == null && bAt == null) return a.uid.compareTo(b.uid);
        if (aAt == null) return 1;
        if (bAt == null) return -1;
        final byTime = aAt.compareTo(bAt);
        return byTime != 0 ? byTime : a.uid.compareTo(b.uid);
      });
      losers.addAll(group.skip(1).map((member) => member.uid));
    }
    return losers;
  }

  void _applyRoomMembers(
    RoomModel room,
    List<RoomMember> rawMembers, {
    bool force = false,
  }) {
    final liveRoom = currentRoom;
    if (liveRoom == null || liveRoom.id != room.id) return;
    // Room Mode can shrink/grow the seats after joining (e.g. 15 -> 5).
    // The captured join-time room still has the old count, so building
    // seats from it made seats longer than seatLocked and the seat UI
    // threw a RangeError. Always use the live room's seat count.
    final seatCount = liveRoom.seatCount;
    _lastRawMembers = rawMembers;
    // Members whose heartbeat stopped (app killed while seated) are gone:
    // hide their seat/online presence and clean their doc up best-effort.
    final now = DateTime.now();
    final staleMembers = rawMembers
        .where((member) => member.uid != authUid && member.isStaleAt(now))
        .toList();
    if (staleMembers.isNotEmpty) {
      _cleanupStaleMembers(room, staleMembers);
      rawMembers = rawMembers
          .where((member) => !staleMembers.contains(member))
          .toList();
      seatRequestByUid.removeWhere(
        (uid, _) => staleMembers.any((member) => member.uid == uid),
      );
      seatInviteByUid.removeWhere(
        (uid, _) => staleMembers.any((member) => member.uid == uid),
      );
      seatInviteFromByUid.removeWhere(
        (uid, _) => staleMembers.any((member) => member.uid == uid),
      );
    }
    if (authUid != null &&
        inRoom &&
        !rawMembers.any((member) => member.uid == authUid)) {
      // Member doc missing is a presence failure, not a kick (kick sets
      // online=false). Repair it and keep a synthetic self so members
      // count, seat and voice peers do not collapse to zero meanwhile.
      _repairPresence();
      rawMembers = [
        ...rawMembers,
        RoomMember(
          uid: authUid!,
          zomeoId: myProfile?.zomeoId ?? '',
          nickname: myProfile?.nickname ?? me.name,
          country: myProfile?.country ?? me.country,
          level: myProfile?.level ?? me.level,
          role: room.hostUid == authUid ? 'host' : 'member',
          seatIndex: micIndex,
          muted: muted,
          online: true,
          equippedFrameId: myProfile?.equippedFrameId ?? '',
          equippedSeatFrameId: myProfile?.equippedSeatFrameId ?? '',
          equippedMicWaveId: myProfile?.equippedMicWaveId ?? '',
          equippedVehicleId: myProfile?.equippedVehicleId ?? '',
          equippedEntryId: myProfile?.equippedEntryId ?? '',
          avatarUrl: myProfile?.avatarUrl ?? '',
          avatarPreset: myProfile?.avatarPreset ?? '',
          lastSeenAt: DateTime.now(),
        ),
      ];
    }
    // My seat/chat DP must always be the live profile DP, never the
    // stale snapshot stored in the member doc at join time. Override
    // locally at once and push the fresh value to the member doc so
    // everyone else's seat/chat updates live too.
    final profile = myProfile;
    if (profile != null && authUid != null) {
      rawMembers = rawMembers
          .map(
            (member) => member.uid == authUid
                ? _copyMember(
                    member,
                    // Own mic seat/chat frame is the live profile
                    // frame, never the join-time member snapshot:
                    // equipping in Store/My Dress must show on the
                    // seat at once, even before decor sync lands.
                    equippedFrameId: profile.equippedFrameId,
                    equippedSeatFrameId: profile.equippedSeatFrameId,
                    equippedMicWaveId: profile.equippedMicWaveId,
                    equippedVehicleId: profile.equippedVehicleId,
                    equippedEntryId: profile.equippedEntryId,
                    avatarUrl: profile.avatarUrl,
                    avatarPreset: profile.avatarPreset,
                  )
                : member,
          )
          .toList();
      final stored = _lastRawMembers
          .where((member) => member.uid == authUid)
          .firstOrNull;
      final syncKey = '${room.id}|${profile.avatarUrl}|${profile.avatarPreset}';
      if (stored != null &&
          (stored.avatarUrl != profile.avatarUrl ||
              stored.avatarPreset != profile.avatarPreset) &&
          _lastAvatarSyncKey != syncKey) {
        _lastAvatarSyncKey = syncKey;
        _updateMemberFields(authUid!, {
          'avatarUrl': profile.avatarUrl,
          'avatarPreset': profile.avatarPreset,
        });
      }
    }
    final currentUids = rawMembers.map((member) => member.uid).toSet();
    if (!_membersBaselineDone) {
      _membersBaselineDone = true;
    } else {
      // A recipient who left the room loses their sending badge, so
      // coming back in does not revive it; a new gift shows it again.
      // Name-keyed legacy entries cannot be matched to a uid here.
      _sessionSeatGifts.removeWhere(
        (key, _) => !key.startsWith('name:') && !currentUids.contains(key),
      );
      _optimisticSeatGifts.removeWhere((uid, _) => !currentUids.contains(uid));
      _optimisticSeatGiftAmounts.removeWhere(
        (uid, _) => !currentUids.contains(uid),
      );
      _sessionSeatGiftTotals.removeWhere(
        (key, _) => !key.startsWith('name:') && !currentUids.contains(key),
      );
    }
    // Duplicate-seat winner from the SERVER seat time only. The
    // old first-seen-on-this-phone fallback differed per phone, so
    // two phones could pick different winners for the same seat
    // (legacy members with no seatSinceAt). Missing server time
    // loses to a known one; both missing breaks the tie by uid --
    // identical on every phone.
    final seatSince = <String, DateTime?>{
      for (final member in rawMembers)
        if (member.seatIndex >= 0)
          member.uid: member.seatSinceAt ?? _memberSeatSince[member.uid],
    };
    final loserUids = duplicateSeatLosers(rawMembers, seatSince, seatCount);
    var members = rawMembers
        .map(
          (member) => loserUids.contains(member.uid)
              ? _copyMember(member, seatIndex: -1, muted: true)
              : member,
        )
        .toList();
    // Room Mode shrank the mic seats: anyone beyond the new count
    // is off the mic on every phone. Their own client also writes
    // seatIndex -1 (self-eviction in the room-doc listener), so no
    // admin has to write another member's doc.
    members = members
        .map(
          (member) => member.seatIndex >= seatCount
              ? _copyMember(member, seatIndex: -1, muted: true)
              : member,
        )
        .toList();
    final self = members.where((member) => member.uid == authUid).firstOrNull;
    roomChatMuted = self?.chatMuted ?? roomChatMuted;
    if (self != null && loserUids.contains(self.uid)) {
      _seatIntentAt = null;
      micIndex = -1;
      muted = true;
      me.muted = true;
      backendError = 'That seat was just taken.';
      _syncSeat(-1, true);
    } else if (self != null) {
      // Host mute always wins immediately: seat intent must never
      // keep the mic open against a host mute for 15 seconds.
      mutedByHost = self.mutedByHost;
      if (self.mutedByHost) {
        muted = true;
        me.muted = true;
        _seatIntentMuted = true;
        voiceService.setMuted(true);
      }
      final intentAt = _seatIntentAt;
      final intentFresh =
          !force &&
          _seatIntentIndex < seatCount &&
          intentAt != null &&
          DateTime.now().difference(intentAt) < const Duration(seconds: 15) &&
          (self.seatIndex != _seatIntentIndex ||
              self.muted != _seatIntentMuted);
      if (intentFresh) {
        members = members
            .map(
              (member) => member.uid == authUid
                  ? _copyMember(
                      member,
                      seatIndex: _seatIntentIndex,
                      muted: self.mutedByHost ? true : _seatIntentMuted,
                    )
                  : member,
            )
            .toList();
        _seatIntentTimer?.cancel();
        final intentSession = _roomSession;
        _seatIntentTimer = Timer(const Duration(milliseconds: 15100), () {
          // Same room re-entered is a new session: a stale timer
          // must not force-apply over the fresh seat intent.
          if (currentRoom?.id == room.id && intentSession == _roomSession) {
            _applyRoomMembers(room, _lastRawMembers, force: true);
          }
        });
      } else {
        micIndex = self.seatIndex;
        muted = self.muted;
        me.muted = self.muted;
        if (self.seatIndex == _seatIntentIndex &&
            self.muted == _seatIntentMuted) {
          _seatIntentAt = null;
        }
      }
    }
    roomMembers = members;
    if (members.any((member) => member.uid == authUid && member.online)) {
      _clearStaleJoinError();
    }
    final nextSeats = List<AppUser?>.filled(seatCount, null);
    for (final member in members) {
      if (member.seatIndex >= 0 && member.seatIndex < seatCount) {
        nextSeats[member.seatIndex] = AppUser(
          id: int.tryParse(member.zomeoId) ?? 0,
          uid: member.uid,
          name: member.nickname,
          level: member.level,
          country: member.country,
          bio: '',
          muted: member.muted,
          equippedFrameId: member.uid == authUid
              ? (myProfile?.equippedFrameId ?? member.equippedFrameId)
              : member.equippedFrameId,
          equippedSeatFrameId: member.uid == authUid
              ? (myProfile?.equippedSeatFrameId ?? member.equippedSeatFrameId)
              : member.equippedSeatFrameId,
          equippedMicWaveId: member.equippedMicWaveId,
          equippedVehicleId: member.equippedVehicleId,
          equippedEntryId: member.equippedEntryId,
          vipTier: member.uid == authUid ? vipTier : member.vipTier,
          svipTier: member.uid == authUid ? svipTier : member.svipTier,
          goldenId: member.goldenId,
          zomeoId: member.zomeoId,
          avatarUrl: member.avatarUrl,
          avatarPreset: member.avatarPreset,
          reactionEmoji: member.reactionEmoji,
          reactionAt: member.reactionAt,
          tags: member.tags,
        );
      }
    }
    seats = nextSeats;
    if (seatLocked.length != seatCount) {
      seatLocked = List<bool>.generate(
        seatCount,
        (index) => index < seatLocked.length && seatLocked[index],
      );
    }
    if (micIndex >= seatCount) {
      _forceLeaveSeat('The room mode changed, so that mic seat was removed.');
      return;
    }
    if (micIndex >= 0 && micIndex < seatLocked.length && seatLocked[micIndex]) {
      _forceLeaveSeat('That seat was locked by the host.');
      return;
    }
    voiceService.updateMembers(
      members,
      localSeated: micIndex >= 0,
      localMuted: muted || mutedByHost,
      hostMuted: mutedByHost,
    );
    notifyListeners();
  }

  /// Send an emoji reaction above my seat. Returns an error message to
  /// show, or null on success. Seated users only.
  Future<String?> sendEmojiReaction(String emoji) async {
    final room = currentRoom;
    if (room == null || authUid == null) return 'Join a room first.';
    if (micIndex < 0 || micIndex >= seats.length) {
      return 'Take a mic seat first, then send a reaction.';
    }
    if (!EmojiReactions.isValid(emoji)) return 'Unknown emoji.';
    final now = DateTime.now();
    final seat = seats[micIndex];
    if (seat != null) {
      seats[micIndex] = seat.copyWith(reactionEmoji: emoji, reactionAt: now);
      notifyListeners();
    }
    EmojiReactions.markUsed(emoji);
    // Ayome: the picked emoji also lands in room chat as a big
    // emoji card, so everyone sees it in chat as well as on the
    // seat frame. Chat-muted users still get the seat emoji.
    if (!isGloballyMuted && !roomChatMuted) {
      sendRoomChat(emoji);
    }
    if (!room.isReal || Firebase.apps.isEmpty) return null;
    try {
      await roomService.sendReaction(
        roomId: room.id,
        uid: authUid!,
        emoji: emoji,
      );
      return null;
    } catch (error) {
      return friendlyErrorText('Reaction could not send', error);
    }
  }

  void _forceLeaveSeat(String message) {
    if (micIndex < 0) return;
    if (micIndex < seats.length) seats[micIndex] = null;
    micIndex = -1;
    muted = true;
    me.muted = true;
    _seatIntentAt = DateTime.now();
    _seatIntentIndex = -1;
    _seatIntentMuted = true;
    backendError = message;
    _syncSeat(-1, true);
    _updateVoice(localSeated: false, localMuted: true);
    notifyListeners();
  }

  void _roomTick() {
    if (currentRoom == null) return;
    if (pkActive) {
      notifyListeners();
    } else if (pkStatus == 'active' && pkEnded && !_pkEndWritten) {
      _pkEndWritten = true;
      notifyListeners();
      if (currentRoom!.isReal && currentRoom!.hostUid == authUid) {
        endPk();
      }
    }
    _syncLiveSession();
    if (_tick % 10 == 0) _expireStaleMembers();
    _tick++;
    if (boxSeconds > 0) boxSeconds--;
    if (_tick % 15 == 0) {
      final mi = missions.indexWhere(
        (m) => m.title == 'Stay in a room for 10 minutes',
      );
      if (mi >= 0 && missions[mi].progress < missions[mi].target) {
        missions[mi] = missions[mi].copyWith(
          progress: missions[mi].progress + 1,
        );
        notifyListeners();
      }
    }
  }

  Future<void> leaveRoom({bool silent = false}) async {
    final leaving = currentRoom;
    final session = _roomSession;
    // Sending badges belong to this room visit only: leaving drops
    // them, and re-entering starts with none until a new gift.
    clearSeatSendingSession();
    if (leaving != null) lastExitedRoomId = leaving.id;
    _roomTimer?.cancel();
    _roomTimer = null;
    _stopPresenceHeartbeat();
    _membersSub?.cancel();
    _selfMemberSub?.cancel();
    _messagesRetryTimer?.cancel();
    _messagesGeneration++;
    _membersRetryTimer?.cancel();
    _membersGeneration++;
    _roomDocRetryTimer?.cancel();
    _roomDocGeneration++;
    _selfMemberRetryTimer?.cancel();
    _selfMemberGeneration++;
    _roomMusicRetryTimer?.cancel();
    _roomMusicGeneration++;
    _messagesSub?.cancel();
    _roomDocSub?.cancel();
    _roomMusicSub?.cancel();
    _membersSub = null;
    _selfMemberSub = null;
    _messagesSub = null;
    _roomDocSub = null;
    _roomMusicSub = null;
    _seatIntentTimer?.cancel();
    _seatIntentAt = null;
    voiceStatus = VoiceStatus.idle;
    voiceError = null;
    speakingUids = {};
    speakingLevels = {};
    seatRequestByUid = {};
    seatInviteByUid = {};
    seatInviteFromByUid = {};
    pkStatus = 'idle';
    pkAuid = '';
    pkBuid = '';
    pkStartedAt = null;
    pkEndsAt = null;
    final wasMusicOwner = isRoomMusicOwner;
    roomMusic = null;
    roomMusicLoading = false;
    roomMusicError = null;
    if (currentRoom?.id == leaving?.id && session == _roomSession) {
      currentRoom = null;
      roomMembers = [];
      roomChat = [];
      _pendingRoomChat.clear();
      _localSentRoomMessageIds.clear();
      _roomChatBaselineIds = null;
      _roomChatBaselineAnchored = false;
      _roomChatSessionStart = null;
      _lastRawMembers = [];
      roomChatMuted = false;
      inRoom = false;
      roomMinimised = false;
      micIndex = -1;
      muted = true;
      mutedByHost = false;
    }
    await _stopLiveSession();
    // Room switch: enterRoomModel does not await this leave, so by
    // now a new room may already be playing its song locally.
    // Stopping local music here killed the new room's song with no
    // new snapshot to restart it. The new room's music listener
    // syncs (or stops) playback itself.
    if (session == _roomSession) {
      await roomMusicService.stopLocal();
    }
    if (wasMusicOwner &&
        leaving != null &&
        leaving.isReal &&
        currentRoom?.id != leaving.id &&
        Firebase.apps.isNotEmpty) {
      try {
        await roomMusicService.stopBroadcast(leaving.id);
      } catch (_) {}
    }
    if (session == _roomSession) {
      await voiceService.stop();
    }
    if (leaving != null &&
        leaving.isReal &&
        authUid != null &&
        // Back in the same room already (A -> B -> A switch): this
        // stale leave must not set the fresh presence offline.
        currentRoom?.id != leaving.id &&
        Firebase.apps.isNotEmpty) {
      try {
        await roomService.leaveRoom(leaving.id, authUid!);
      } catch (_) {
        if (session == _roomSession) {
          backendError = 'Leave room update failed.';
        }
      }
    }
    if (!silent && !_disposed) notifyListeners();
  }

  /// Host deletes their own useless/duplicate room from Edit room.
  /// The personal room can never be deleted this way. Leaves first
  /// so voice/music/membership stop cleanly, then deletes the room
  /// document and frees its room number.
  Future<void> deleteCurrentRoom() async {
    final room = currentRoom;
    if (room == null || !room.isReal) {
      throw StateError('No room is open.');
    }
    if (room.isPersonalRoom) {
      throw StateError('Your personal room cannot be deleted.');
    }
    if (room.hostUid != authUid) {
      throw StateError('Only the room host can delete this room.');
    }
    await leaveRoom(silent: true);
    await roomService.deleteRoom(room);
    liveRooms = liveRooms.where((r) => r.id != room.id).toList();
    notifyListeners();
  }

  void _syncLiveSession() {
    if (micIndex >= 0 && inRoom && authUid != null && !isGuest) {
      if (_liveSessionStart == null) {
        _liveSessionStart = DateTime.now();
        _liveCheckpoint = _liveSessionStart;
        _liveHeartbeat?.cancel();
        // 240s, not 60s: each flush is a Firestore transaction
        // write. Clean leave/seat-off still flushes at once in
        // _stopLiveSession; only an app kill can lose the last
        // partial segment. 240 stays under the rules 300s chunk.
        _liveHeartbeat = Timer.periodic(
          const Duration(seconds: 240),
          (_) => _flushLiveTime(),
        );
      }
    } else if (_liveSessionStart != null) {
      _stopLiveSession();
    }
  }

  Future<void> _flushLiveTime() async {
    final uid = authUid;
    final checkpoint = _liveCheckpoint;
    if (uid == null || checkpoint == null) return;
    final now = DateTime.now();
    final segments = HostStatsCalc.splitByPktDay(
      checkpoint.toUtc(),
      now.toUtc(),
    );
    if (segments.isEmpty) return;
    _liveCheckpoint = now;
    try {
      for (final segment in segments) {
        await hostStatsService.addLiveSeconds(uid, segment.key, segment.value);
      }
    } catch (_) {
      if (_liveSessionStart != null) _liveCheckpoint = checkpoint;
    }
  }

  Future<void> _stopLiveSession() async {
    if (_liveSessionStart == null) return;
    _liveHeartbeat?.cancel();
    _liveHeartbeat = null;
    await _flushLiveTime();
    _liveSessionStart = null;
    _liveCheckpoint = null;
    if (!_disposed) notifyListeners();
  }

  void minimiseRoom() {
    roomMinimised = true;
    notifyListeners();
  }

  void resumeRoom() {
    roomMinimised = false;
    notifyListeners();
  }

  /// Patch one member in the local list at once so members list,
  /// profile card and chat identity agree with the seat the moment
  /// it changes, not only after the members snapshot round-trip.
  void _patchLocalMember(
    String uid, {
    int? seatIndex,
    bool? muted,
    bool? mutedByHost,
  }) {
    roomMembers = roomMembers
        .map(
          (m) => m.uid == uid
              ? _copyMember(
                  m,
                  seatIndex: seatIndex,
                  muted: muted,
                  mutedByHost: mutedByHost,
                )
              : m,
        )
        .toList();
  }

  /// Write a seat change to Firestore immediately (never wait for
  /// the presence heartbeat). Returns whether it landed, so
  /// moderator actions can revert their local state on failure
  /// instead of showing a seat/mute the other phone never got.
  Future<bool> _syncSeat(
    int seatIndex,
    bool isMuted, {
    String? uid,
    bool? mutedByHost,
  }) async {
    final room = currentRoom;
    final targetUid = uid ?? authUid;
    if (room == null ||
        !room.isReal ||
        targetUid == null ||
        Firebase.apps.isEmpty) {
      return true;
    }
    final session = _roomSession;
    final moderator = targetUid != authUid;
    try {
      await roomService.updateSeat(
        roomId: room.id,
        uid: targetUid,
        seatIndex: seatIndex,
        muted: isMuted,
        mutedByHost: mutedByHost,
        moderator: moderator,
      );
      _clearStaleJoinError();
      // Re-mirror frame/VIP/tags when seated: join-time decor sync
      // may have been denied by older published rules, and this is
      // the moment the other phone must see the frame. Cached for a
      // minute per decor state: every mute toggle used to re-run
      // the whole multi-write decor sync, burning quota and
      // flooding every member listener with reads.
      final profile = myProfile;
      if (targetUid == authUid && profile != null && seatIndex >= 0) {
        final key =
            '${room.id}|${profile.nickname}|${profile.level}|'
            '${profile.equippedFrameId}|${profile.equippedSeatFrameId}|'
            '${profile.equippedMicWaveId}|${profile.equippedVehicleId}|'
            '${profile.equippedEntryId}|${profile.vipTier}|'
            '${profile.svipTier}|${profile.goldenId}|'
            '${profile.tags.join(',')}|${profile.familyId}|'
            '${profile.avatarUrl}|${profile.avatarPreset}|'
            '${profile.zomeoId}';
        final lastAt = _lastDecorSyncAt;
        if (key != _lastDecorSyncKey ||
            lastAt == null ||
            DateTime.now().difference(lastAt) > const Duration(seconds: 60)) {
          _lastDecorSyncKey = key;
          _lastDecorSyncAt = DateTime.now();
          unawaited(roomService.syncMemberDecor(room.id, profile));
        }
      }
      return true;
    } catch (error) {
      // Member doc may be missing/offline if the join write failed earlier;
      // re-join once, then retry the seat update.
      final profile = myProfile;
      if (targetUid == authUid && profile != null) {
        try {
          await roomService.joinRoom(room, profile);
          if (session != _roomSession || currentRoom?.id != room.id) {
            // Left/switched during repair: no ghost seat/presence
            // in the old room, and no stale leave over a fresh
            // presence when already back in that room.
            if (currentRoom?.id != room.id) {
              try {
                await roomService.leaveRoom(room.id, targetUid);
              } catch (_) {}
            }
            return false;
          }
          await roomService.updateSeat(
            roomId: room.id,
            uid: targetUid,
            seatIndex: seatIndex,
            muted: isMuted,
            mutedByHost: mutedByHost,
          );
          _clearStaleJoinError();
          return true;
        } catch (retryError) {
          if (session == _roomSession && currentRoom?.id == room.id) {
            backendError = friendlyErrorText('Seat update failed', retryError);
            notifyListeners();
          }
          return false;
        }
      }
      if (session == _roomSession && currentRoom?.id == room.id) {
        backendError = friendlyErrorText('Seat update failed', error);
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> _updateVoice({
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) {
    // Host mute is enforced in the voice grant itself (subscribe-
    // only token), not just the mic toggle: every voice update
    // carries it so a seated host-muted user never asks the token
    // server for a publisher grant it must refuse.
    localMuted = localMuted || mutedByHost;
    if (mutedByHost) requestPermission = false;
    final uid = authUid;
    if (uid == null || currentRoom == null || !currentRoom!.isReal) {
      return Future.value(true);
    }
    final members = roomMembers
        .map(
          (member) => member.uid == uid
              ? _copyMember(
                  member,
                  seatIndex: localSeated ? micIndex : -1,
                  muted: localMuted,
                )
              : member,
        )
        .toList();
    if (!members.any((member) => member.uid == uid)) {
      members.add(
        RoomMember(
          uid: uid,
          nickname: me.name,
          country: me.country,
          level: me.level,
          role: currentRoom!.hostUid == uid ? 'host' : 'member',
          seatIndex: localSeated ? micIndex : -1,
          muted: localMuted,
          online: true,
        ),
      );
    }
    return voiceService.updateMembers(
      members,
      localSeated: localSeated,
      localMuted: localMuted,
      requestPermission: requestPermission,
      hostMuted: mutedByHost,
    );
  }

  bool get _isRoomHost =>
      currentRoom != null &&
      currentRoom!.isReal &&
      currentRoom!.hostUid == authUid;

  /// My moderation rank in the current room: manager role, profile
  /// tags, room member role and host post, whichever is highest.
  int get myRoomRank {
    var rank = RoomModeration.rankForRole(adminUser?.role ?? '');
    // Host/agency tags alone do not grant moderation in another
    // room; supervisor/admin/moderator tags do. Rules mirror this.
    final tagRank = RoomModeration.rankForTags(myProfile?.tags ?? const []);
    if (tagRank >= 60 && tagRank > rank) rank = tagRank;
    final self = roomMembers.where((m) => m.uid == authUid).firstOrNull;
    final memberRank = RoomModeration.rankForRole(self?.role ?? '');
    if (memberRank > rank) rank = memberRank;
    if (_isRoomHost && rank < 50) rank = 50;
    if (currentRoom?.isReal != true && currentRoom?.hostId == 0 && rank < 50) {
      rank = 50;
    }
    return rank;
  }

  int roomRankOfMember(RoomMember? member, {Iterable<String> tags = const []}) {
    var rank = RoomModeration.rankForRole(member?.role ?? '');
    final tagRank = RoomModeration.rankForTags(tags);
    if (tagRank > rank) rank = tagRank;
    if (member != null &&
        member.uid.isNotEmpty &&
        member.uid == currentRoom?.hostUid &&
        rank < 50) {
      rank = 50;
    }
    return rank;
  }

  /// Only the host and roles above the host (moderator, admin,
  /// supervisor/global manager) may clear the room chat for everyone.
  /// A regular member or co-host seated in the room cannot. Firestore
  /// rules enforce the same rank on the clear-chat system message.
  bool get canClearRoomChat => myRoomRank >= 50;

  /// Room Mode (mic seat count / Birthday Boss seat) can be changed
  /// from inside the room by the room owner (host) or an admin-and-
  /// above post (Admin, Super Admin, Global Manager, Owner).
  /// Moderator/co-host/member cannot. Firestore rules mirror this:
  /// host branch or actorRoomRank >= 80 on the mode fields only.
  bool get canChangeRoomMode =>
      currentRoom != null && (_isRoomHost || myRoomRank >= 80);

  /// True while a Room Mode write is waiting for the server. The
  /// local Firestore snapshot flips the seats immediately, so the
  /// sheet must show "Applying", never "already in this mode",
  /// until the server accepts -- a rejected write reverts the
  /// seats, which is exactly the apply-then-back behaviour seen
  /// on the phone when the latest rules were not published yet.
  bool roomModeSaving = false;
  String _pendingRoomModeKey = '';

  String _roomModeKey(String mode, int count, bool bossSeat) =>
      '$mode|$count|$bossSeat';

  bool isPendingRoomMode({
    required String roomMode,
    required int micSeatCount,
    required bool bossSeat,
  }) {
    if (!roomModeSaving) return false;
    final mode = RoomModel.normalizeMode(roomMode);
    final count = RoomModel.normalizeSeatCount(
      micSeatCount,
      roomMode: mode,
      bossSeat: bossSeat,
    );
    return _pendingRoomModeKey == _roomModeKey(mode, count, bossSeat);
  }

  bool isCurrentRoomMode({
    required String roomMode,
    required int micSeatCount,
    required bool bossSeat,
  }) {
    final room = currentRoom;
    if (room == null) return false;
    final mode = RoomModel.normalizeMode(roomMode);
    final count = RoomModel.normalizeSeatCount(
      micSeatCount,
      roomMode: mode,
      bossSeat: bossSeat,
    );
    if (isPendingRoomMode(
      roomMode: mode,
      micSeatCount: count,
      bossSeat: bossSeat,
    )) {
      return false;
    }
    return room.roomMode == mode &&
        room.seatCount == count &&
        room.bossSeat == bossSeat;
  }

  /// Applies a Room Mode change live for everyone in the room.
  /// Returns an English error to show, or null on success.
  Future<String?> changeRoomMode({
    required String roomMode,
    required int micSeatCount,
    required bool bossSeat,
  }) async {
    final room = currentRoom;
    if (room == null) return 'Join a room first.';
    if (roomModeSaving) return 'Room mode is already applying. Please wait.';
    if (!canChangeRoomMode) {
      return 'Only the room owner or an admin can change the room mode.';
    }
    final mode = RoomModel.normalizeMode(roomMode);
    final count = RoomModel.normalizeSeatCount(
      micSeatCount,
      roomMode: mode,
      bossSeat: bossSeat,
    );
    if (isCurrentRoomMode(
      roomMode: mode,
      micSeatCount: count,
      bossSeat: bossSeat,
    )) {
      return 'The current room is already in this mode';
    }
    final locks = List<bool>.generate(
      count,
      (index) => index < seatLocked.length && seatLocked[index],
    );
    if (room.isReal && Firebase.apps.isNotEmpty) {
      roomModeSaving = true;
      _pendingRoomModeKey = _roomModeKey(mode, count, bossSeat);
      notifyListeners();
      try {
        await roomService
            .updateRoomSettings(
              room.id,
              roomMode: mode,
              micSeatCount: count,
              bossSeat: bossSeat,
              seatLocks: locks,
            )
            .timeout(const Duration(seconds: 20));
      } catch (error) {
        roomModeSaving = false;
        _pendingRoomModeKey = '';
        notifyListeners();
        return friendlyErrorText('Room mode could not save', error);
      }
      roomModeSaving = false;
      _pendingRoomModeKey = '';
    }
    currentRoom = room.copyWith(
      roomMode: mode,
      micSeatCount: count,
      bossSeat: bossSeat,
      seatLocks: locks,
    );
    seats = List<AppUser?>.generate(
      count,
      (index) => index < seats.length ? seats[index] : null,
    );
    seatLocked = locks;
    roomMembers = roomMembers
        .map(
          (member) => member.seatIndex >= count
              ? _copyMember(member, seatIndex: -1, muted: true)
              : member,
        )
        .toList();
    if (micIndex >= count) {
      _forceLeaveSeat('The room mode changed, so that mic seat was removed.');
    }
    voiceService.updateMembers(
      roomMembers,
      localSeated: micIndex >= 0,
      localMuted: muted || mutedByHost,
      hostMuted: mutedByHost,
    );
    notifyListeners();
    return null;
  }

  bool canModerateMember(
    RoomMember? member, {
    Iterable<String> targetTags = const [],
  }) {
    if (member == null) return false;
    // A room admin can never moderate the room host.
    if (member.uid.isNotEmpty && member.uid == currentRoom?.hostUid) {
      return false;
    }
    return RoomModeration.canModerate(
      actorRank: myRoomRank,
      targetRank: roomRankOfMember(member, tags: targetTags),
      isSelf: member.uid.isNotEmpty && member.uid == authUid,
    );
  }

  /// Chat-mute / unmute. Returns an English error to show, or null.
  Future<String?> setRoomChatMuted(
    String uid,
    bool chatMuted, {
    Iterable<String> targetTags = const [],
  }) async {
    final room = currentRoom;
    final member = roomMembers.where((m) => m.uid == uid).firstOrNull;
    if (room == null || member == null) return 'User is not in this room.';
    if (!canModerateMember(member, targetTags: targetTags)) {
      return 'You cannot mute someone with a higher or equal role.';
    }
    if (room.isReal && Firebase.apps.isNotEmpty) {
      try {
        await roomService.setChatMuted(
          roomId: room.id,
          uid: uid,
          chatMuted: chatMuted,
        );
      } catch (error) {
        return friendlyErrorText(
          chatMuted ? 'Chat mute failed' : 'Chat unmute failed',
          error,
        );
      }
    }
    roomMembers = roomMembers
        .map((m) => m.uid == uid ? _copyMember(m, chatMuted: chatMuted) : m)
        .toList();
    notifyListeners();
    return null;
  }

  /// Kick a member out of the room (10-minute rejoin block).
  /// Returns an English error to show, or null on success.
  Future<String?> kickRoomMember(
    String uid, {
    Iterable<String> targetTags = const [],
  }) async {
    final room = currentRoom;
    final member = roomMembers.where((m) => m.uid == uid).firstOrNull;
    if (room == null || member == null) return 'User is not in this room.';
    if (!canModerateMember(member, targetTags: targetTags)) {
      return 'You cannot kick someone with a higher or equal role.';
    }
    if (room.isReal && Firebase.apps.isNotEmpty) {
      try {
        await roomService.kickMember(
          roomId: room.id,
          uid: uid,
          nickname: member.nickname,
          kickedBy: authUid ?? '',
        );
      } catch (error) {
        return friendlyErrorText('Kick failed', error);
      }
    }
    roomMembers = roomMembers.where((m) => m.uid != uid).toList();
    _sessionSeatGifts.remove(uid);
    _optimisticSeatGifts.remove(uid);
    for (var i = 0; i < seats.length; i++) {
      if (seats[i]?.uid == uid) seats[i] = null;
    }
    notifyListeners();
    return null;
  }

  void _markSeatIntent(int index, bool isMuted) {
    _seatIntentAt = DateTime.now();
    _seatIntentIndex = index;
    _seatIntentMuted = isMuted;
  }

  void takeSeat(int index, {bool startMuted = false}) {
    if (mutedByHost) startMuted = true;
    if (currentRoom == null ||
        index < 0 ||
        index >= seats.length ||
        seats[index] != null ||
        (index < seatLocked.length && seatLocked[index]) ||
        micIndex == index) {
      return;
    }
    final previousIndex = micIndex;
    final previousMuted = muted;
    final seatSession = _roomSession;
    if (micIndex >= 0 && micIndex < seats.length) seats[micIndex] = null;
    seats[index] = me;
    micIndex = index;
    muted = startMuted;
    me.muted = startMuted;
    _markSeatIntent(index, startMuted);
    if (authUid != null) {
      _patchLocalMember(authUid!, seatIndex: index, muted: startMuted);
    }
    notifyListeners();
    // Seat must reach Firestore immediately: the other phone only
    // builds a voice peer when it sees this member seated. Waiting for
    // mic-permission/voice setup first left peers unbuilt (no awaz).
    _syncSeat(index, startMuted).then((ok) {
      // Seat write failed for good (repair already retried): revert
      // at once to the seat the server still holds, instead of
      // showing a seat the other phone never got for 15 seconds
      // while voice asks for a grant the token server must refuse.
      if (ok ||
          seatSession != _roomSession ||
          micIndex != index ||
          _seatIntentIndex != index) {
        return;
      }
      if (index < seats.length && seats[index]?.uid == authUid) {
        seats[index] = null;
      }
      final restoreIndex =
          previousIndex >= 0 &&
              previousIndex < seats.length &&
              seats[previousIndex] == null
          ? previousIndex
          : -1;
      micIndex = restoreIndex;
      muted = restoreIndex >= 0 ? (previousMuted || mutedByHost) : true;
      me.muted = muted;
      if (restoreIndex >= 0) seats[restoreIndex] = me;
      _markSeatIntent(restoreIndex, muted);
      if (authUid != null) {
        _patchLocalMember(authUid!, seatIndex: restoreIndex, muted: muted);
      }
      _updateVoice(localSeated: restoreIndex >= 0, localMuted: muted);
      notifyListeners();
    });
    _updateVoice(
      localSeated: true,
      localMuted: startMuted,
      requestPermission: true,
    ).then((ok) {
      if (micIndex != index) return;
      if (ok) {
        // Sync the CURRENT state, never the stale startMuted: the
        // user may have muted (or been host-muted) while voice was
        // starting, and re-writing startMuted unmuted them in
        // Firestore against that later action.
        _syncSeat(index, muted || mutedByHost);
      } else {
        if (index < seats.length) seats[index] = null;
        micIndex = -1;
        muted = true;
        me.muted = true;
        _markSeatIntent(-1, true);
        if (authUid != null) {
          _patchLocalMember(authUid!, seatIndex: -1, muted: true);
        }
        if (previousIndex >= 0) _syncSeat(-1, true);
        _updateVoice(localSeated: false, localMuted: true);
        notifyListeners();
      }
    });
  }

  void leaveMic() {
    if (micIndex < 0) return;
    final previousIndex = micIndex;
    final seatSession = _roomSession;
    if (micIndex < seats.length) seats[micIndex] = null;
    micIndex = -1;
    muted = true;
    me.muted = true;
    _markSeatIntent(-1, true);
    if (authUid != null) {
      _patchLocalMember(authUid!, seatIndex: -1, muted: true);
    }
    _syncSeat(-1, true).then((ok) {
      // Leave never landed: the server (and other phone) still
      // hold this seat, so show it again muted and let the user
      // retry, instead of a phantom empty seat here.
      if (ok ||
          seatSession != _roomSession ||
          micIndex != -1 ||
          _seatIntentIndex != -1 ||
          previousIndex >= seats.length ||
          seats[previousIndex] != null) {
        return;
      }
      micIndex = previousIndex;
      muted = true;
      me.muted = true;
      seats[previousIndex] = me;
      _markSeatIntent(previousIndex, true);
      if (authUid != null) {
        _patchLocalMember(authUid!, seatIndex: previousIndex, muted: true);
      }
      _updateVoice(localSeated: true, localMuted: true);
      notifyListeners();
    });
    _updateVoice(localSeated: false, localMuted: true);
    notifyListeners();
  }

  /// A mute write that failed must never flip back to unmuted by
  /// intent expiry: the mic stays muted locally and the seat sync
  /// retries a bounded number of times.
  void _retrySeatMuteSync(int seat, int session, int attempt) {
    Timer(const Duration(seconds: 3), () {
      if (session != _roomSession ||
          micIndex != seat ||
          !muted ||
          _seatIntentIndex != seat ||
          !_seatIntentMuted) {
        return;
      }
      _markSeatIntent(seat, true);
      _syncSeat(seat, true).then((ok) {
        if (!ok && attempt < 2) {
          _retrySeatMuteSync(seat, session, attempt + 1);
        }
      });
    });
  }

  void toggleMic() {
    if (micIndex < 0) {
      final free = seats
          .asMap()
          .entries
          .where(
            (e) =>
                e.value == null &&
                (e.key >= seatLocked.length || !seatLocked[e.key]),
          )
          .map((e) => e.key)
          .toList();
      if (free.isEmpty) return;
      takeSeat(free.first);
      return;
    }
    final seat = micIndex;
    if (muted && mutedByHost) {
      backendError =
          'The host muted your mic. You can unmute when the host '
          'removes the mute.';
      notifyListeners();
      return;
    }
    if (!muted) {
      muted = true;
      me.muted = true;
      _markSeatIntent(seat, true);
      if (authUid != null) _patchLocalMember(authUid!, muted: true);
      final muteSession = _roomSession;
      _syncSeat(seat, true).then((ok) {
        if (!ok) _retrySeatMuteSync(seat, muteSession, 0);
      });
      voiceService.setMuted(true);
      _updateVoice(localSeated: true, localMuted: true);
      notifyListeners();
      return;
    }
    muted = false;
    me.muted = false;
    _markSeatIntent(seat, false);
    if (authUid != null) _patchLocalMember(authUid!, muted: false);
    notifyListeners();
    final unmuteSession = _roomSession;
    _syncSeat(seat, false).then((ok) {
      // Unmute never landed: other phones still show muted, so
      // mute locally too instead of publishing against a muted
      // seat card.
      if (ok ||
          unmuteSession != _roomSession ||
          micIndex != seat ||
          muted ||
          _seatIntentIndex != seat ||
          _seatIntentMuted) {
        return;
      }
      muted = true;
      me.muted = true;
      _markSeatIntent(seat, true);
      if (authUid != null) _patchLocalMember(authUid!, muted: true);
      voiceService.setMuted(true);
      _updateVoice(localSeated: true, localMuted: true);
      notifyListeners();
    });
    _updateVoice(
      localSeated: true,
      localMuted: false,
      requestPermission: true,
    ).then((ok) {
      if (micIndex != seat) return;
      if (ok) {
        // Current state only: a mute/host-mute during the voice
        // start must not be overwritten back to unmuted.
        _syncSeat(seat, muted || mutedByHost);
      } else {
        muted = true;
        me.muted = true;
        _markSeatIntent(seat, true);
        if (authUid != null) _patchLocalMember(authUid!, muted: true);
        voiceService.setMuted(true);
        _updateVoice(localSeated: true, localMuted: true);
        notifyListeners();
      }
    });
  }

  void toggleSeatLock(int index) {
    if (index < 0 || index >= seats.length || index >= seatLocked.length) {
      return;
    }
    if (currentRoom?.isReal == true && !canChangeRoomMode) return;
    final occupant = seats[index];
    final room = currentRoom;
    final previousLocks = List<bool>.of(seatLocked);
    seatLocked[index] = !seatLocked[index];
    if (seatLocked[index]) {
      if (micIndex == index) {
        micIndex = -1;
        muted = true;
        me.muted = true;
        _markSeatIntent(-1, true);
        _updateVoice(localSeated: false, localMuted: true);
      }
      seats[index] = null;
      if (occupant != null && occupant.uid.isNotEmpty) {
        _patchLocalMember(occupant.uid, seatIndex: -1, muted: true);
        _syncSeat(-1, true, uid: occupant.uid).then((ok) {
          // Kick-off failed: restore the occupant locally if the
          // seat is still empty, so this phone agrees with theirs.
          if (!ok &&
              index < seats.length &&
              seats[index] == null &&
              currentRoom?.id == room?.id) {
            seats[index] = occupant;
            _patchLocalMember(
              occupant.uid,
              seatIndex: index,
              muted: occupant.muted,
            );
            notifyListeners();
          }
        });
      }
    }
    if (room != null &&
        room.isReal &&
        canChangeRoomMode &&
        Firebase.apps.isNotEmpty) {
      roomService
          .updateSeatLocks(room.id, seatLocked, title: room.title)
          .catchError((Object error) {
            // Honest local state: a lock that never landed must not
            // keep showing locked here while open on other phones.
            if (currentRoom?.id == room.id &&
                seatLocked.length == previousLocks.length) {
              seatLocked = previousLocks;
            }
            backendError = friendlyErrorText('Seat lock update failed', error);
            notifyListeners();
          });
    }
    notifyListeners();
  }

  bool get allEmptySeatsLocked {
    var hasEmptySeat = false;
    for (var i = 0; i < seats.length; i++) {
      if (seats[i] == null) {
        hasEmptySeat = true;
        if (i >= seatLocked.length || !seatLocked[i]) return false;
      }
    }
    return hasEmptySeat;
  }

  void setAllEmptySeatsLocked(bool locked) {
    if (currentRoom?.isReal == true && !canChangeRoomMode) return;
    final previousLocks = List<bool>.of(seatLocked);
    var changed = false;
    for (var i = 0; i < seats.length; i++) {
      if (i < seatLocked.length &&
          seats[i] == null &&
          seatLocked[i] != locked) {
        seatLocked[i] = locked;
        changed = true;
      }
    }
    if (!changed) return;
    final room = currentRoom;
    final appliedLocks = List<bool>.of(seatLocked);
    if (room != null &&
        room.isReal &&
        canChangeRoomMode &&
        Firebase.apps.isNotEmpty) {
      roomService
          .updateSeatLocks(room.id, seatLocked, title: room.title)
          .catchError((Object error) {
            if (currentRoom?.id == room.id &&
                seatLocked.length == previousLocks.length &&
                seatLocked.toString() == appliedLocks.toString()) {
              seatLocked = previousLocks;
            }
            backendError = friendlyErrorText('Seat lock update failed', error);
            notifyListeners();
          });
    }
    notifyListeners();
  }

  void toggleMuteUser(int index) {
    if (index < 0 || index >= seats.length) return;
    final u = seats[index];
    if (u == null) return;
    // Own seat: this is the local mic toggle, never a moderator
    // write. Writing mutedByHost on your own member doc is denied
    // by rules (self-update must keep mutedByHost unchanged) and
    // the seat repair then recreated the member doc.
    if (u.uid.isNotEmpty && u.uid == authUid) {
      toggleMic();
      return;
    }
    if (currentRoom?.isReal == true &&
        u.uid != authUid &&
        !canModerateMember(
          roomMembers.where((m) => m.uid == u.uid).firstOrNull,
        )) {
      return;
    }
    final member = roomMembers.where((m) => m.uid == u.uid).firstOrNull;
    final wasHostMuted = member?.mutedByHost ?? false;
    final previousMuted = u.muted;
    // Host mute enforces muted+mutedByHost. Removing the host
    // mute restores the publish grant but keeps the mic muted:
    // the user opens their own mic, a moderator never force-opens
    // it. (The old unmute wrote muted=false, so the mic went live
    // on its own seconds later.)
    final nextMuted = true;
    final nextHostMuted = !wasHostMuted;
    u.muted = nextMuted;
    if (u.uid.isNotEmpty) {
      _patchLocalMember(u.uid, muted: nextMuted, mutedByHost: nextHostMuted);
      _syncSeat(index, nextMuted, uid: u.uid, mutedByHost: nextHostMuted).then((
        ok,
      ) {
        if (!ok) {
          u.muted = previousMuted;
          _patchLocalMember(
            u.uid,
            muted: previousMuted,
            mutedByHost: wasHostMuted,
          );
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void kickFromSeat(int index) {
    if (index < 0 || index >= seats.length) return;
    final occupant = seats[index];
    if (occupant == null) return;
    if (currentRoom?.isReal == true &&
        occupant.uid != authUid &&
        !canModerateMember(
          roomMembers.where((m) => m.uid == occupant.uid).firstOrNull,
        )) {
      return;
    }
    if (micIndex == index) {
      micIndex = -1;
      muted = true;
      me.muted = true;
      _markSeatIntent(-1, true);
      _updateVoice(localSeated: false, localMuted: true);
    }
    seats[index] = null;
    if (occupant.uid.isNotEmpty) {
      _patchLocalMember(occupant.uid, seatIndex: -1, muted: true);
      final roomId = currentRoom?.id;
      _syncSeat(-1, true, uid: occupant.uid).then((ok) {
        if (!ok &&
            currentRoom?.id == roomId &&
            index < seats.length &&
            seats[index] == null) {
          seats[index] = occupant;
          _patchLocalMember(
            occupant.uid,
            seatIndex: index,
            muted: occupant.muted,
          );
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  Future<void> retryVoice() async {
    voiceError = null;
    voiceStatus = VoiceStatus.connecting;
    notifyListeners();
    await voiceService.retryVoice();
    if (micIndex >= 0) {
      await _updateVoice(
        localSeated: true,
        localMuted: muted || mutedByHost,
        requestPermission: !muted && !mutedByHost,
      );
    }
  }

  Future<void> toggleSpeaker() async {
    voiceSpeakerOn = !voiceSpeakerOn;
    notifyListeners();
    await voiceService.setSpeakerphone(voiceSpeakerOn);
  }

  bool get canPlayRoomMusic =>
      inRoom &&
      currentRoom?.isReal == true &&
      authUid != null &&
      !isGuest &&
      (micIndex >= 0 || _isRoomHost);

  String _cleanMusicTitle(String name) {
    final withoutExtension = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final clean = withoutExtension.trim();
    if (clean.isEmpty) return 'Untitled song';
    return clean.length > 80 ? clean.substring(0, 80) : clean;
  }

  Future<MusicLibraryItem> addMusicToLibrary({
    required String filePath,
    required int sizeBytes,
    required String filename,
    required String category,
  }) async {
    final uid = authUid;
    if (uid == null || isGuest) {
      throw StateError('Log in to add music.');
    }
    if (!MusicLibraryItem.categories.contains(category)) {
      throw StateError('Select a music category.');
    }
    roomMusicLoading = true;
    roomMusicUploadProgress = 0;
    roomMusicError = null;
    notifyListeners();
    try {
      final url = await cloudinaryService.uploadRoomMusicFile(
        filePath: filePath,
        sizeBytes: sizeBytes,
        filename: filename,
        uid: uid,
        onProgress: (progress) {
          final previous = roomMusicUploadProgress ?? 0;
          // Notify on whole-percent changes only, not every chunk.
          if ((progress * 100).floor() != (previous * 100).floor()) {
            roomMusicUploadProgress = progress;
            notifyListeners();
          }
        },
      );
      final item = await roomMusicService.addToLibrary(
        uid,
        MusicLibraryItem(
          id: '',
          title: _cleanMusicTitle(filename),
          url: url,
          category: category,
          sizeBytes: sizeBytes,
        ),
      );
      if (!musicLibrary.any((existing) => existing.id == item.id)) {
        musicLibrary = [item, ...musicLibrary];
      }
      return item;
    } catch (error) {
      roomMusicError = friendlyErrorText('Music upload failed', error);
      rethrow;
    } finally {
      roomMusicLoading = false;
      roomMusicUploadProgress = null;
      notifyListeners();
    }
  }

  /// Start hearing the picked song immediately while it uploads.
  Future<void> previewLocalMusic(String filePath) async {
    _localMusicPreview = true;
    try {
      await roomMusicService.setVolume(roomMusicVolume);
      await roomMusicService.playLocalFile(filePath);
      unawaited(voiceService.refreshAudioRoute());
    } catch (_) {
      _localMusicPreview = false;
    }
  }

  Future<void> stopLocalMusicPreview() async {
    if (!_localMusicPreview) return;
    _localMusicPreview = false;
    await roomMusicService.stopLocal();
    unawaited(voiceService.refreshAudioRoute());
  }

  String _clampMusicText(String value, int max) {
    final clean = value.trim();
    if (clean.isEmpty) return 'Song';
    return clean.length > max ? clean.substring(0, max) : clean;
  }

  /// Publish is denied when the member doc went offline/stale during a
  /// long upload, so refresh membership (and seat) right before playing.
  Future<void> _ensureRoomMusicMembership() async {
    final room = currentRoom;
    final uid = authUid;
    if (room == null || uid == null || myProfile == null) return;
    final self = roomMembers.where((m) => m.uid == uid).firstOrNull;
    if (self == null || !self.online) {
      await roomService.joinRoom(room, myProfile!);
      if (micIndex >= 0) {
        await roomService.updateSeat(
          roomId: room.id,
          uid: uid,
          seatIndex: micIndex,
          muted: muted,
        );
      }
    } else {
      _sendPresenceHeartbeat();
    }
  }

  Future<void> deleteMusicFromLibrary(MusicLibraryItem item) async {
    final uid = authUid;
    if (uid == null) return;
    await roomMusicService.deleteFromLibrary(uid, item.id);
    musicLibrary = musicLibrary
        .where((existing) => existing.id != item.id)
        .toList();
    notifyListeners();
  }

  Future<void> playRoomMusicItem(
    MusicLibraryItem item, {
    int positionMs = 0,
  }) async {
    final room = currentRoom;
    final uid = authUid;
    if (!canPlayRoomMusic || room == null || uid == null) {
      throw StateError('Take a mic seat first to play music.');
    }
    roomMusicLoading = true;
    roomMusicError = null;
    notifyListeners();
    try {
      // Every field clamped to the Firestore rules limits so a long song
      // name or nickname can never make the publish permission-denied.
      final music = RoomMusicState(
        url: item.url,
        title: _clampMusicText(item.title, 80),
        ownerUid: uid,
        ownerName: _clampMusicText(myProfile?.nickname ?? me.name, 40),
        playing: true,
        positionMs: positionMs < 0 ? 0 : positionMs,
        startedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
        loop: roomMusic?.loop ?? false,
        libraryId: _clampMusicText(item.id, 128),
        category: MusicLibraryItem.categories.contains(item.category)
            ? item.category
            : 'Trending',
      );
      await _ensureRoomMusicMembership();
      try {
        await roomMusicService.publish(room.id, music);
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') rethrow;
        // Member doc may have gone stale mid-upload: rejoin and retry once.
        await roomService.joinRoom(room, myProfile!);
        if (micIndex >= 0) {
          await roomService.updateSeat(
            roomId: room.id,
            uid: uid,
            seatIndex: micIndex,
            muted: muted,
          );
        }
        await roomMusicService.publish(room.id, music);
      }
      _localMusicPreview = false;
      roomMusic = music;
      await roomMusicService.setVolume(roomMusicVolume);
      await roomMusicService.sync(music);
      unawaited(voiceService.refreshAudioRoute());
    } catch (error) {
      roomMusicError = friendlyErrorText('Music playback failed', error);
      rethrow;
    } finally {
      roomMusicLoading = false;
      notifyListeners();
    }
  }

  Future<void> _publishRoomMusic(RoomMusicState music) async {
    final room = currentRoom;
    if (room == null || !canControlRoomMusic) return;
    await roomMusicService.publish(room.id, music);
    roomMusic = music;
    await roomMusicService.sync(music);
    // Pause/resume/seek also move Android audio focus between the
    // media stream and the voice communication session.
    unawaited(voiceService.refreshAudioRoute());
    notifyListeners();
  }

  Future<void> toggleRoomMusicPlayback() async {
    final music = roomMusic;
    if (music == null || !canControlRoomMusic) return;
    final now = DateTime.now();
    final position = music.playing
        ? music.positionAt(now)
        : roomMusicService.player.position;
    await _publishRoomMusic(
      music.copyWith(
        playing: !music.playing,
        positionMs: position.inMilliseconds,
        startedAtEpochMs: music.playing ? 0 : now.millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> seekRoomMusic(Duration position) async {
    final music = roomMusic;
    if (music == null || !canControlRoomMusic) return;
    await _publishRoomMusic(
      music.copyWith(
        positionMs: position.inMilliseconds,
        startedAtEpochMs: music.playing
            ? DateTime.now().millisecondsSinceEpoch
            : 0,
      ),
    );
  }

  Future<void> toggleRoomMusicLoop() async {
    final music = roomMusic;
    if (music == null || !canControlRoomMusic) return;
    final now = DateTime.now();
    await _publishRoomMusic(
      music.copyWith(
        loop: !music.loop,
        positionMs: music.positionAt(now).inMilliseconds,
        startedAtEpochMs: music.playing ? now.millisecondsSinceEpoch : 0,
      ),
    );
  }

  Future<void> playAdjacentRoomMusic(int direction) async {
    final music = roomMusic;
    if (music == null || musicLibrary.isEmpty || !isRoomMusicOwner) return;
    final index = musicLibrary.indexWhere(
      (item) => item.id == music.libraryId || item.url == music.url,
    );
    final nextIndex = index < 0 ? 0 : (index + direction) % musicLibrary.length;
    await playRoomMusicItem(
      musicLibrary[nextIndex < 0 ? nextIndex + musicLibrary.length : nextIndex],
    );
  }

  Future<void> stopRoomMusic() async {
    final room = currentRoom;
    if (room == null || !canControlRoomMusic) return;
    await roomMusicService.stopBroadcast(room.id);
    roomMusic = null;
    await roomMusicService.stopLocal();
    unawaited(voiceService.refreshAudioRoute());
    notifyListeners();
  }

  Future<void> setRoomMusicVolume(double volume) async {
    roomMusicVolume = volume.clamp(0, 1).toDouble();
    notifyListeners();
    await roomMusicService.setVolume(roomMusicVolume);
  }

  void toggleRoomLock() {
    final room = currentRoom;
    if (room == null || (room.isReal && !_isRoomHost)) return;
    roomLocked = !roomLocked;
    notifyListeners();
    if (room.isReal && Firebase.apps.isNotEmpty) {
      roomService.updateRoomSettings(room.id, isLocked: roomLocked).catchError((
        Object error,
      ) {
        roomLocked = !roomLocked;
        backendError = 'Room lock update failed.';
        notifyListeners();
      });
    }
  }

  Future<bool> _updateMemberFields(
    String uid,
    Map<String, dynamic> fields,
  ) async {
    final room = currentRoom;
    if (room == null || !room.isReal || Firebase.apps.isEmpty) return false;
    final ref = FirebaseFirestore.instance
        .collection('rooms')
        .doc(room.id)
        .collection('members')
        .doc(uid);
    final core = <String, dynamic>{
      for (final entry in fields.entries)
        if (RoomService.publishedMemberFields.contains(entry.key))
          entry.key: entry.value,
    };
    // Published rules: self-update allows core+updatedAt, host-on-other
    // allows seat fields without updatedAt, seatRequest/seatInvite
    // fields need the local rules published. Try each shape so the
    // seat/mute part always lands even when request fields cannot.
    final attempts = <Map<String, dynamic>>[
      {...fields, 'updatedAt': FieldValue.serverTimestamp()},
      fields,
      if (core.isNotEmpty) {...core, 'updatedAt': FieldValue.serverTimestamp()},
      if (core.isNotEmpty) core,
    ];
    Object? lastError;
    for (final payload in attempts) {
      try {
        await ref.update(payload);
        return true;
      } on FirebaseException catch (error) {
        lastError = error;
        if (error.code != 'permission-denied' && error.code != 'not-found') {
          break;
        }
        if (error.code == 'not-found' && uid == authUid) {
          _repairPresence();
        }
      } catch (error) {
        lastError = error;
        break;
      }
    }
    if (core.isNotEmpty && lastError != null) {
      backendError = friendlyErrorText('Seat update failed', lastError);
      notifyListeners();
    }
    return false;
  }

  Future<void> requestSeat(int index) async {
    if (authUid == null || micIndex >= 0 || index < 0 || index >= seats.length)
      return;
    await _updateMemberFields(authUid!, {'seatRequestIndex': index});
  }

  Future<void> cancelSeatRequest() async {
    if (authUid == null) return;
    await _updateMemberFields(authUid!, {'seatRequestIndex': -1});
  }

  Future<void> approveSeatRequest(RoomMember member) async {
    if (!_isRoomHost) return;
    final index = seatRequestByUid[member.uid] ?? -1;
    if (index < 0 || index >= seats.length) return;
    if (seats[index] != null ||
        (index < seatLocked.length && seatLocked[index])) {
      backendError = index < seatLocked.length && seatLocked[index]
          ? 'Unlock that seat before approving.'
          : 'That seat is already taken.';
      notifyListeners();
      return;
    }
    await _updateMemberFields(member.uid, {
      'seatIndex': index,
      'muted': true,
      'seatRequestIndex': -1,
    });
  }

  Future<void> declineSeatRequest(RoomMember member) async {
    if (!_isRoomHost) return;
    await _updateMemberFields(member.uid, {'seatRequestIndex': -1});
  }

  Future<void> inviteToSeat(RoomMember member, int index) async {
    if (!_isRoomHost || member.seatIndex >= 0) return;
    if (index < 0 ||
        index >= seats.length ||
        seats[index] != null ||
        (index < seatLocked.length && seatLocked[index])) {
      return;
    }
    await _updateMemberFields(member.uid, {
      'seatInviteIndex': index,
      'seatInviteFromUid': authUid,
    });
  }

  Future<void> acceptSeatInvite() async {
    final index = mySeatInviteIndex;
    if (authUid == null || index < 0) return;
    await _updateMemberFields(authUid!, {
      'seatInviteIndex': -1,
      'seatInviteFromUid': '',
    });
    if (index >= seats.length ||
        seats[index] != null ||
        (index < seatLocked.length && seatLocked[index])) {
      backendError = 'That invited seat is no longer free.';
      notifyListeners();
      return;
    }
    takeSeat(index);
  }

  Future<void> declineSeatInvite() async {
    if (authUid == null) return;
    await _updateMemberFields(authUid!, {
      'seatInviteIndex': -1,
      'seatInviteFromUid': '',
    });
  }

  Future<bool> startPk(
    RoomMember a,
    RoomMember b, {
    int durationSeconds = 180,
  }) async {
    final room = currentRoom;
    if (room == null || !_isRoomHost || Firebase.apps.isEmpty) return false;
    if (a.uid == b.uid || a.seatIndex < 0 || b.seatIndex < 0) {
      backendError = 'PK needs two different seated users.';
      notifyListeners();
      return false;
    }
    final names = roomMembers.map((member) => member.nickname).toList();
    if (a.nickname == b.nickname ||
        names.where((name) => name == a.nickname).length != 1 ||
        names.where((name) => name == b.nickname).length != 1) {
      backendError =
          'PK cannot start while a participant name is shared in this room.';
      notifyListeners();
      return false;
    }
    final duration = durationSeconds.clamp(60, 600);
    try {
      await FirebaseFirestore.instance.collection('rooms').doc(room.id).update({
        'pkStatus': 'active',
        'pkAuid': a.uid,
        'pkAName': a.nickname,
        'pkBuid': b.uid,
        'pkBName': b.nickname,
        'pkStartedAt': FieldValue.serverTimestamp(),
        'pkEndsAt': Timestamp.fromDate(
          DateTime.now().add(Duration(seconds: duration)),
        ),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      backendError = 'PK could not start.';
      notifyListeners();
      return false;
    }
  }

  Future<void> endPk({bool clear = false}) async {
    final room = currentRoom;
    if (room == null || !_isRoomHost || Firebase.apps.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('rooms').doc(room.id).update({
        'pkStatus': clear ? 'idle' : 'ended',
        if (clear) 'pkAuid': '',
        if (clear) 'pkAName': '',
        if (clear) 'pkBuid': '',
        if (clear) 'pkBName': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      backendError = 'PK update failed.';
      notifyListeners();
    }
  }

  void sendRoomChat(String rawText, {ChatMessage? replyTo}) {
    if (rawText.trim().isEmpty || currentRoom == null) return;
    if (isGloballyMuted) {
      backendError = globalMuteMessage;
      notifyListeners();
      return;
    }
    if (roomChatMuted) {
      backendError = const RoomChatMutedException().message;
      notifyListeners();
      return;
    }
    // Bad words from the panel list are masked before the message
    // is shown or sent, with a clear notice to the sender.
    final text = appConfig.maskBadWords(rawText);
    if (text != rawText) backendError = AppConfig.badWordNotice;
    final room = currentRoom!;
    if (room.isReal && myProfile != null && Firebase.apps.isNotEmpty) {
      final messageId =
          '${authUid}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
      _localSentRoomMessageIds.add(messageId);
      final pending = ChatMessage(
        id: messageId,
        senderUid: authUid ?? '',
        sender: myProfile!.nickname,
        text: text.trim(),
        isMe: true,
        avatarUrl: myProfile!.avatarUrl,
        vipTier: vipTier,
        svipTier: svipTier,
        level: senderLevel,
        goldenId: myProfile!.goldenId,
        senderZomeoId: myProfile!.zomeoId,
        senderTags: myProfile!.tags,
        equippedFrameId: myProfile!.equippedFrameId,
        replyToId: replyTo?.id ?? '',
        replyToSender: replyTo?.sender ?? '',
        replyToText: replyTo == null
            ? ''
            : (replyTo.imageUrl.isNotEmpty ? 'Photo' : replyTo.text),
        // Local send time: ordering and the clear-chat filter place
        // the pending line correctly before the server confirms it.
        createdAt: DateTime.now(),
      );
      _pendingRoomChat.add(pending);
      roomChat = [...roomChat, pending];
      notifyListeners();
      final sendSession = _roomSession;
      roomService
          .sendMessage(
            roomId: room.id,
            sender: myProfile!,
            text: text,
            hostUid: room.hostUid,
            messageId: messageId,
            replyToId: replyTo?.id ?? '',
            replyToSender: replyTo?.sender ?? '',
            replyToText: replyTo == null
                ? ''
                : (replyTo.imageUrl.isNotEmpty ? 'Photo' : replyTo.text),
            knownConfig: appConfig,
          )
          .catchError((Object error) {
            _pendingRoomChat.removeWhere((m) => m.id == messageId);
            roomChat = roomChat.where((m) => m.id != messageId).toList();
            // A failure from the previous room must not banner
            // over the room the user has since switched to.
            if (sendSession == _roomSession && currentRoom?.id == room.id) {
              backendError = error is RoomChatMutedException
                  ? error.message
                  : friendlyErrorText('Message could not send', error);
            }
            notifyListeners();
          });
      return;
    }
    roomChat.add(
      ChatMessage(
        sender: me.name,
        text: text.trim(),
        isMe: true,
        replyToId: replyTo?.id ?? '',
        replyToSender: replyTo?.sender ?? '',
        replyToText: replyTo == null
            ? ''
            : (replyTo.imageUrl.isNotEmpty ? 'Photo' : replyTo.text),
      ),
    );
    notifyListeners();
  }

  void sendRoomChatImage(String imageUrl) {
    if (imageUrl.isEmpty || currentRoom == null) return;
    if (isGloballyMuted) {
      backendError = globalMuteMessage;
      notifyListeners();
      return;
    }
    if (roomChatMuted) {
      backendError = const RoomChatMutedException().message;
      notifyListeners();
      return;
    }
    final room = currentRoom!;
    if (room.isReal && myProfile != null && Firebase.apps.isNotEmpty) {
      final messageId =
          '${authUid}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
      _localSentRoomMessageIds.add(messageId);
      final pending = ChatMessage(
        id: messageId,
        senderUid: authUid ?? '',
        sender: myProfile!.nickname,
        text: '[Image]',
        isMe: true,
        imageUrl: imageUrl,
        avatarUrl: myProfile!.avatarUrl,
        vipTier: vipTier,
        svipTier: svipTier,
        level: senderLevel,
        goldenId: myProfile!.goldenId,
        senderZomeoId: myProfile!.zomeoId,
        senderTags: myProfile!.tags,
        equippedFrameId: myProfile!.equippedFrameId,
        createdAt: DateTime.now(),
      );
      _pendingRoomChat.add(pending);
      roomChat = [...roomChat, pending];
      notifyListeners();
      final sendSession = _roomSession;
      roomService
          .sendImageMessage(
            roomId: room.id,
            sender: myProfile!,
            imageUrl: imageUrl,
            hostUid: room.hostUid,
            messageId: messageId,
          )
          .catchError((Object error) {
            _pendingRoomChat.removeWhere((m) => m.id == messageId);
            roomChat = roomChat.where((m) => m.id != messageId).toList();
            if (sendSession == _roomSession && currentRoom?.id == room.id) {
              backendError = error is RoomChatMutedException
                  ? error.message
                  : friendlyErrorText('Image could not send', error);
            }
            notifyListeners();
          });
      return;
    }
    roomChat.add(
      ChatMessage(
        sender: me.name,
        text: '[Image]',
        isMe: true,
        imageUrl: imageUrl,
      ),
    );
    notifyListeners();
  }

  void addRoomChat(ChatMessage m) {
    roomChat.add(m);
    notifyListeners();
  }

  Future<void> sendGiftTo({
    required String recipientUid,
    required String recipientName,
    bool personal = false,
    String? optimisticToken,
    GiftModel? capturedGift,
    int? capturedQuantity,
  }) async {
    if (capturedGift == null &&
        (selectedGiftIndex == null ||
            selectedGiftIndex! < 0 ||
            selectedGiftIndex! >= gifts.length)) {
      throw const EconomyException('Choose a gift first.');
    }
    if (myProfile == null) {
      throw const EconomyException('Sign in to send a gift.');
    }
    final quotaBlockedUntil = _giftQuotaBlockedUntil;
    if (quotaBlockedUntil != null &&
        DateTime.now().isBefore(quotaBlockedUntil)) {
      throw const EconomyException(
        'Gifts are unavailable right now. Today’s service limit '
        'has been reached. Please try again later.',
      );
    }
    // Personal gift from a profile: the recipient does not need to
    // be seated or in a room, and neither does the sender. When the
    // sender is in a room, the gift still shows in that room's chat.
    final room = currentRoom;
    if (!personal && room == null) {
      throw const EconomyException('Join a room to send a gift.');
    }
    // Captured gift/quantity: multi/whole sends must not change
    // gift mid-send if the panel selection changes.
    final gift = capturedGift ?? gifts[selectedGiftIndex!];
    final quantity = capturedQuantity ?? giftQuantity;
    final key =
        '${authUid}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    final total = gift.price * quantity;
    // Sending/Receiving totals move NOW, so the LV/heart tag,
    // milestone badge and Level screen progress change with the
    // gift instead of waiting for the wallet stream. The server
    // transaction writes the same totals; failure rolls this back.
    if (_optimisticGiftTotals[key] == null) {
      final selfGift = recipientUid == authUid;
      _optimisticGiftTotals[key] = (
        amount: total,
        selfGift: selfGift,
        baseSent: effectiveTotalGiftSent,
        baseReceived: effectiveTotalGiftReceived,
        confirmed: false,
      );
      notifyListeners();
    }
    // Everything the sender sees happens NOW, before any network
    // await: seat gift box + total, centre popup, room chat line
    // and the WIN banner (which reads the latest gift chat line).
    // The transaction runs behind it; on failure the optimistic
    // line rolls back and the sheet shows the error.
    if (room != null) {
      showSeatSendingNow(
        [(uid: recipientUid, name: recipientName)],
        gift: gift,
        quantity: quantity,
        token: optimisticToken ?? key,
      );
      final rebate = EconomyCatalog.rebateForGift(gift, total);
      _localSentRoomMessageIds.add(key);
      final line = ChatMessage(
        id: key,
        senderUid: authUid ?? '',
        sender: myProfile!.nickname,
        text: rebate > 0
            ? 'sent ${gift.name} x$quantity to $recipientName '
                  '($total coins) rebate $rebate'
            : 'sent ${gift.name} x$quantity to $recipientName '
                  '($total coins)',
        isGift: true,
        isMe: true,
        avatarUrl: myProfile!.avatarUrl,
        equippedFrameId: myProfile!.equippedFrameId,
        vipTier: vipTier,
        svipTier: myProfile!.svipTier,
        level: senderLevel,
        goldenId: myProfile!.goldenId,
        senderTags: myProfile!.tags,
        senderZomeoId: myProfile!.zomeoId,
        recipientUid: recipientUid,
        recipientName: recipientName,
        giftName: gift.name,
        giftQuantity: quantity,
        createdAt: DateTime.now(),
      );
      rememberSessionSeatGifts([line], showPopup: false);
      _pendingRoomChat.removeWhere((m) => m.id == key);
      _pendingRoomChat.add(line);
      if (!roomChat.any((m) => m.id == key)) {
        roomChat = [...roomChat, line];
      }
      notifyListeners();
    }
    void rollback() => rollbackOptimisticGift(
      key: key,
      recipientUid: recipientUid,
      amount: total,
    );
    // Gift transaction writes a room message, which needs an online
    // member doc. Refresh presence, but reuse a refresh from the
    // last few seconds (multi/whole-room sends) instead of paying
    // join + seat writes again for every recipient in sequence.
    final memberOnline = roomMembers.any((m) => m.uid == authUid && m.online);
    final presenceFresh =
        room != null &&
        (memberOnline ||
            (_giftPresenceRoomId == room.id &&
                _giftPresenceSeat == micIndex &&
                _giftPresenceMuted == muted &&
                _giftPresenceAt != null &&
                DateTime.now().difference(_giftPresenceAt!).inSeconds < 15));
    if (room != null && !presenceFresh) {
      try {
        await roomService.joinRoom(room, myProfile!);
      } catch (_) {
        // No gift went out, so no sending box may stay on the seat.
        rollback();
        rethrow;
      }
      if (micIndex >= 0) {
        try {
          await roomService.updateSeat(
            roomId: room.id,
            uid: authUid!,
            seatIndex: micIndex,
            muted: muted,
          );
        } catch (_) {}
      }
      _giftPresenceAt = DateTime.now();
      _giftPresenceRoomId = room.id;
      _giftPresenceSeat = micIndex;
      _giftPresenceMuted = muted;
    }
    var sentTotal = total;
    try {
      sentTotal = await economyService.sendGift(
        sender: myProfile!,
        recipientUid: recipientUid,
        recipientName: recipientName,
        room: room,
        gift: gift,
        quantity: quantity,
        idempotencyKey: key,
        knownConfig: appConfig,
      );
    } on FirebaseException catch (error) {
      if (error.code == 'resource-exhausted') {
        // Spark quota resets around 1pm PKT. Block until that
        // reset instead of a fixed 30 minutes that either retries
        // too early (burning reads) or blocks after reset.
        final nowPkt = DateTime.now().toUtc().add(const Duration(hours: 5));
        var resetPkt = DateTime.utc(nowPkt.year, nowPkt.month, nowPkt.day, 13);
        if (!resetPkt.isAfter(nowPkt)) {
          resetPkt = resetPkt.add(const Duration(days: 1));
        }
        _giftQuotaBlockedUntil = resetPkt.subtract(const Duration(hours: 5));
        endGiftCombo();
      }
      if (error.code != 'permission-denied') {
        rollback();
        throw EconomyException(
          friendlyErrorText('Gift could not be sent', error),
        );
      }
      if (room != null) {
        try {
          await roomService.joinRoom(room, myProfile!);
        } catch (_) {
          rollback();
          rethrow;
        }
        _giftPresenceAt = DateTime.now();
        _giftPresenceRoomId = room.id;
        _giftPresenceSeat = micIndex;
        _giftPresenceMuted = muted;
      }
      try {
        sentTotal = await economyService.sendGift(
          sender: myProfile!,
          recipientUid: recipientUid,
          recipientName: recipientName,
          room: room,
          gift: gift,
          quantity: quantity,
          idempotencyKey: key,
          knownConfig: appConfig,
        );
      } on FirebaseException catch (retryError) {
        rollback();
        throw EconomyException(
          friendlyErrorText('Gift could not be sent', retryError),
        );
      } catch (_) {
        rollback();
        rethrow;
      }
    } catch (_) {
      rollback();
      rethrow;
    }
    // The optimistic chat line already shows; the server copy has
    // the same id, so the stream replaces it, never doubles it.
    // Big gift: announce it on the marquee at the top of EVERY
    // room, not just this one. Spam limit: one banner per sender
    // per 20 seconds (multi/whole-room sends announce once), and
    // the doc id is the gift transaction key (create-only rules).
    final pendingTotal = _optimisticGiftTotals[key];
    if (pendingTotal != null) {
      // Reconcile with the exact server total (a panel price
      // override can differ from the price on screen), then keep
      // the Exp until the wallet snapshot reflects it.
      _optimisticGiftTotals[key] = (
        amount: sentTotal,
        selfGift: pendingTotal.selfGift,
        baseSent: pendingTotal.baseSent,
        baseReceived: pendingTotal.baseReceived,
        confirmed: true,
      );
      _pruneReflectedGiftTotals();
    }
    final giftTotal = sentTotal;
    if (room != null &&
        giftTotal >= GlobalGiftBanner.minCoins &&
        Firebase.apps.isNotEmpty &&
        (_lastGlobalBannerAt == null ||
            DateTime.now().difference(_lastGlobalBannerAt!).inSeconds >= 20)) {
      _lastGlobalBannerAt = DateTime.now();
      final recipientMember = roomMembers
          .where((m) => m.uid == recipientUid)
          .firstOrNull;
      unawaited(
        FirebaseFirestore.instance
            .collection('globalGiftBanners')
            .doc(key)
            .set({
              // Banner rules cap names at 80, avatar at 500 and
              // room name at 120: clip instead of silently losing
              // the banner for a long legacy nickname/title.
              'senderUid': authUid ?? '',
              'senderName': myProfile!.nickname.length <= 80
                  ? myProfile!.nickname
                  : myProfile!.nickname.substring(0, 80),
              'senderAvatarUrl': myProfile!.avatarUrl.length <= 500
                  ? myProfile!.avatarUrl
                  : '',
              'senderZomeoId': myProfile!.zomeoId.length <= 20
                  ? myProfile!.zomeoId
                  : myProfile!.zomeoId.substring(0, 20),
              'recipientUid': recipientUid,
              'recipientName': recipientName.length <= 80
                  ? recipientName
                  : recipientName.substring(0, 80),
              'recipientZomeoId': (recipientMember?.zomeoId ?? '').length <= 20
                  ? (recipientMember?.zomeoId ?? '')
                  : (recipientMember?.zomeoId ?? '').substring(0, 20),
              'giftId': gift.id,
              'giftName': gift.name,
              'quantity': quantity,
              'coins': giftTotal,
              'roomId': room.id,
              'roomName': room.title.length <= 120
                  ? room.title
                  : room.title.substring(0, 120),
              'roomNumber': room.roomNumber,
              'createdAt': FieldValue.serverTimestamp(),
            })
            .catchError((Object _) {}),
      );
    }
    final mi = missions.indexWhere((m) => m.title == 'Send a gift');
    if (mi >= 0) missions[mi] = missions[mi].copyWith(progress: 1);
    giftFlyText = '${gift.name} x$quantity';
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      giftFlyText = null;
      notifyListeners();
    });
  }

  /// Multi-select gift: exactly the selected seated users get the
  /// gift (self included when selected). Each recipient is a full
  /// gift transaction, so beans, chat line and the seat sending
  /// badge land per recipient. Balance for ALL recipients is
  /// checked first so it never half-sends for lack of coins.
  Future<int> sendGiftToMultiple(
    List<({String uid, String name})> recipients, {
    bool startCombo = true,
  }) async {
    final seen = <String>{};
    final targets = [
      for (final r in recipients)
        if (r.uid.isNotEmpty && seen.add(r.uid)) r,
    ];
    if (targets.isEmpty) {
      throw const EconomyException('Select at least one person.');
    }
    if (selectedGiftIndex == null ||
        selectedGiftIndex! < 0 ||
        selectedGiftIndex! >= gifts.length) {
      throw const EconomyException('Choose a gift first.');
    }
    final capturedGift = appConfig.pricedGift(gifts[selectedGiftIndex!]);
    final capturedQuantity = giftQuantity;
    final total = capturedGift.price * capturedQuantity * targets.length;
    if (total > availableGiftCoins) {
      throw EconomyException(
        'Not enough coins. You need '
        '${formatNumber(total - availableGiftCoins)} more.',
      );
    }
    // Every selected seat shows its sending box at once, not one
    // by one as each transaction lands.
    final token =
        'multi_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    showSeatSendingNow(
      targets,
      gift: capturedGift,
      quantity: capturedQuantity,
      token: token,
    );
    // Fresh Send in a room starts the combo: panel already closed,
    // pink Combo button + blue x1 banner show at once.
    final comboCost = total;
    if (startCombo && currentRoom != null) {
      startGiftCombo(targets, gift: capturedGift, quantity: capturedQuantity);
    }
    var sent = 0;
    try {
      for (final r in targets) {
        await sendGiftTo(
          recipientUid: r.uid,
          recipientName: r.name,
          optimisticToken: token,
          capturedGift: capturedGift,
          capturedQuantity: capturedQuantity,
        );
        sent++;
      }
    } catch (error) {
      // The failed recipient already rolled back; only the ones
      // never reached still carry the pre-shown amount.
      clearSeatSending(
        targets.skip(sent + 1).map((r) => r.uid),
        amountEach: capturedGift.price * capturedQuantity,
      );
      if (sent > 0) {
        throw EconomyException(
          'The gift was sent to $sent of ${targets.length} people. '
          '${friendlyErrorText('Gift could not be sent', error)}',
        );
      }
      rethrow;
    } finally {
      if (startCombo && currentRoom != null) {
        _giftComboReservedCoins -= comboCost;
        if (_giftComboReservedCoins < 0) _giftComboReservedCoins = 0;
      }
    }
    return sent;
  }

  /// Whole-room gift: every seated member gets the gift, including
  /// the sender's own seat.
  Future<int> sendGiftToWholeRoom() async {
    final seen = <String>{};
    final recipients = <RoomMember>[];
    for (final m in roomMembers) {
      if (!m.online || m.seatIndex < 0) continue;
      if (m.uid.isEmpty) continue;
      if (!seen.add(m.uid)) continue;
      recipients.add(m);
    }
    if (recipients.isEmpty) {
      throw const EconomyException(
        'No one is seated in the room to send a gift to.',
      );
    }
    final token =
        'whole_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    final capturedGift =
        selectedGiftIndex != null &&
            selectedGiftIndex! >= 0 &&
            selectedGiftIndex! < gifts.length
        ? appConfig.pricedGift(gifts[selectedGiftIndex!])
        : null;
    final capturedQuantity = giftQuantity;
    if (capturedGift != null) {
      showSeatSendingNow(
        [for (final m in recipients) (uid: m.uid, name: m.nickname)],
        gift: capturedGift,
        quantity: capturedQuantity,
        token: token,
      );
    }
    // Balance for the WHOLE room first, like multi-select: a
    // whole-room gift must never half-send and then fail on coins.
    if (capturedGift != null) {
      final wholeTotal =
          capturedGift.price * capturedQuantity * recipients.length;
      if (wholeTotal > availableGiftCoins) {
        clearSeatSending(
          recipients.map((m) => m.uid),
          amountEach: capturedGift.price * capturedQuantity,
        );
        throw EconomyException(
          'Not enough coins. You need '
          '${formatNumber(wholeTotal - availableGiftCoins)} more.',
        );
      }
    }
    var sent = 0;
    try {
      for (final m in recipients) {
        await sendGiftTo(
          recipientUid: m.uid,
          recipientName: m.nickname,
          optimisticToken: token,
          capturedGift: capturedGift,
          capturedQuantity: capturedQuantity,
        );
        sent++;
      }
    } catch (error) {
      clearSeatSending(
        recipients.skip(sent + 1).map((m) => m.uid),
        amountEach: capturedGift == null
            ? null
            : capturedGift.price * capturedQuantity,
      );
      if (sent > 0) {
        throw EconomyException(
          'The gift was sent to $sent people, but not to the rest. '
          '${friendlyErrorText('Gift could not be sent', error)}',
        );
      }
      rethrow;
    }
    return sent;
  }

  void claimTreasureBox() {
    if (boxSeconds > 0 || currentRoom == null) return;
    boxSeconds = 60;
    giftFlyText = 'Treasure opened';
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      giftFlyText = null;
      notifyListeners();
    });
  }

  void recharge(int packIndex) {}

  Future<void> claimDailyReward() async {
    if (myProfile == null) {
      throw const EconomyException('Sign in to claim the daily reward.');
    }
    await economyService.claimDailyReward(myProfile!);
    checkedInToday = true;
    notifyListeners();
  }

  void checkIn() {}

  void claimMission(int index) {}

  void withdraw(int amount, String method) {}

  Future<void> buyVip(int tier) async {
    if (myProfile == null) throw const EconomyException('Sign in to join VIP.');
    final key =
        '${authUid}_vip${tier}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    await economyService.buyStoreItem(
      profile: myProfile!,
      item: EconomyCatalog.vipItem(tier),
      idempotencyKey: key,
      days: EconomyCatalog.vipDays,
      label: 'VIP $tier for ${EconomyCatalog.vipDays} days',
    );
    notifyListeners();
  }

  Future<void> saveProfileDetails(String name, String bio) async {
    final profile = myProfile;
    if (profile == null) throw StateError('Sign in to edit your profile.');
    await phase5Service.saveProfileDetails(
      uid: profile.uid,
      nickname: name.trim(),
      bio: bio.trim(),
    );
    myProfile = profile.copyWith(nickname: name.trim(), bio: bio.trim());
    me = me.copyWith(name: name.trim(), bio: bio.trim());
    notifyListeners();
  }

  void updateProfile(String name, String bio) {
    me = me.copyWith(name: name, bio: bio);
    notifyListeners();
  }

  void setHostStatus(String s) {
    hostStatus = s;
    notifyListeners();
  }

  void createRoom(String name, String category) {
    final room = RoomModel(
      id: (80000 + _random.nextInt(9999)).toString(),
      title: name,
      hostId: 0,
      category: category,
      online: 1,
    );
    myRooms.insert(0, room);
    notifyListeners();
    enterRoom(room.id);
  }

  /// Clear the room chat for everyone in the room. Host and above
  /// only; returns false (and changes nothing) for anyone else. The
  /// clear-chat system message hides everything before it on every
  /// member's screen, including members who join later in this
  /// session view.
  Future<bool> clearRoomChat() async {
    if (!canClearRoomChat) return false;
    final room = currentRoom;
    if (room?.isReal == true && myProfile != null) {
      final session = _roomSession;
      final previousChat = roomChat;
      final previousPending = List<ChatMessage>.of(_pendingRoomChat);
      final welcome = roomChat
          .where((message) => message.isSystem && message.sender.isEmpty)
          .take(1)
          .toList();
      roomChat = welcome;
      _pendingRoomChat.clear();
      notifyListeners();
      try {
        await roomService.clearChat(
          roomId: room!.id,
          sender: myProfile!,
          hostUid: room.hostUid,
        );
        return true;
      } catch (error) {
        // Clear never landed: restore the chat instead of showing
        // an empty room here while everyone else still sees it.
        if (session == _roomSession && currentRoom?.id == room!.id) {
          roomChat = previousChat;
          _pendingRoomChat
            ..clear()
            ..addAll(previousPending);
          backendError = friendlyErrorText('Chat could not clear', error);
          notifyListeners();
        }
        return false;
      }
    }
    roomChat.clear();
    _pendingRoomChat.clear();
    notifyListeners();
    return true;
  }

  bool claimLuckyBag() {
    if (luckyBagClaimed) return false;
    luckyBagClaimed = true;
    return true;
  }

  void setPrivacyToggle(String key, bool v) {
    if (key == 'online') showOnline = v;
    if (key == 'messages') allowMessages = v;
    if (key == 'visitors') showVisitors = v;
    if (key == 'fansList') fansListVisible = v;
    if (key == 'followList') followListVisible = v;
    if (key == 'hideMyRoom') hideMyRoom = v;
    if (key == 'newFollowersNews') newFollowersNews = v;
    if (key == 'invisibleVisit') invisibleVisit = v;
    if (key == 'mysteriousVisitor') mysteriousVisitor = v;
    notifyListeners();
    persistSettings();
  }

  /// Real room admin: the room host sets the member's role in
  /// Firestore, so the admin keeps seat/chat moderation in this
  /// room on every phone and after rejoining.
  Future<void> setRoomAdmin(String uid, bool makeAdmin) async {
    final room = currentRoom;
    if (room == null || !room.isReal || room.hostUid != authUid) {
      throw StateError('Only the room host can change room admins.');
    }
    await roomService.setMemberRole(
      room.id,
      uid,
      makeAdmin ? 'admin' : 'member',
    );
    notifyListeners();
  }

  Future<void> buyStoreItem(StoreItem item) async {
    if (myProfile == null) {
      throw const EconomyException('Sign in to use the store.');
    }
    final key =
        '${authUid}_store_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    await economyService.buyStoreItem(
      profile: myProfile!,
      item: item,
      idempotencyKey: key,
    );
    // Purchased frame/entry/etc. equips immediately, replacing the
    // previous one in its category (one at a time, never stacked).
    if (item.equipField.isNotEmpty) {
      try {
        await equipStoreItem(item);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> buySvip(int tier) async {
    if (myProfile == null) {
      throw const EconomyException('Sign in to join SVIP.');
    }
    final key =
        '${authUid}_svip${tier}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    await economyService.buyStoreItem(
      profile: myProfile!,
      item: EconomyCatalog.svipItem(tier),
      idempotencyKey: key,
      days: EconomyCatalog.svipDays,
      label: 'SVIP $tier for ${EconomyCatalog.svipDays} days',
    );
    notifyListeners();
  }

  /// True when [item] is the one equipped item in its category.
  bool isEquipped(StoreItem item) =>
      item.equipField.isNotEmpty &&
      (myProfile?.equippedIdFor(item.equipField) ?? '') == item.id;

  void _applyEquipped(String field, String itemId) {
    final profile = myProfile!;
    myProfile = profile.copyWith(
      equippedFrameId: field == 'equippedFrameId' ? itemId : null,
      equippedSeatFrameId: field == 'equippedSeatFrameId' ? itemId : null,
      equippedMicWaveId: field == 'equippedMicWaveId' ? itemId : null,
      equippedVehicleId: field == 'equippedVehicleId' ? itemId : null,
      equippedEntryId: field == 'equippedEntryId' ? itemId : null,
    );
    me = AppUser(
      id: me.id,
      uid: me.uid,
      name: me.name,
      level: me.level,
      country: me.country,
      bio: me.bio,
      muted: me.muted,
      equippedFrameId: myProfile!.equippedFrameId,
      equippedSeatFrameId: myProfile!.equippedSeatFrameId,
      equippedMicWaveId: myProfile!.equippedMicWaveId,
      equippedVehicleId: myProfile!.equippedVehicleId,
      equippedEntryId: myProfile!.equippedEntryId,
      avatarPreset: myProfile!.avatarPreset,
      avatarUrl: myProfile!.avatarUrl,
      vipTier: me.vipTier,
      svipTier: me.svipTier,
      goldenId: me.goldenId,
      zomeoId: me.zomeoId,
      tags: me.tags,
    );
    // Patch the live seat/member lists at once: the mic seat reads
    // `seats`, not myProfile, so without this an equip/unequip only
    // appeared after the member snapshot round-trip (or not at all
    // when decor sync was denied), and the seat kept the old frame.
    final uid = authUid;
    if (uid != null && uid.isNotEmpty) {
      seats = seats
          .map(
            (seat) => seat != null && seat.uid == uid
                ? seat.copyWith(
                    equippedFrameId: myProfile!.equippedFrameId,
                    equippedSeatFrameId: myProfile!.equippedSeatFrameId,
                    equippedMicWaveId: myProfile!.equippedMicWaveId,
                    equippedVehicleId: myProfile!.equippedVehicleId,
                    equippedEntryId: myProfile!.equippedEntryId,
                  )
                : seat,
          )
          .toList();
      RoomMember patch(RoomMember member) => member.uid == uid
          ? _copyMember(
              member,
              equippedFrameId: myProfile!.equippedFrameId,
              equippedSeatFrameId: myProfile!.equippedSeatFrameId,
              equippedMicWaveId: myProfile!.equippedMicWaveId,
              equippedVehicleId: myProfile!.equippedVehicleId,
              equippedEntryId: myProfile!.equippedEntryId,
            )
          : member;
      roomMembers = roomMembers.map(patch).toList();
      _lastRawMembers = _lastRawMembers.map(patch).toList();
      final room = currentRoom;
      if (room != null && room.isReal) {
        unawaited(roomService.syncMemberDecor(room.id, myProfile!));
      }
    }
    notifyListeners();
  }

  /// Equips [item], replacing whatever was equipped in its category.
  /// One frame / seat / mic wave / car at a time — never stacked.
  Future<void> equipStoreItem(StoreItem item) async {
    if (myProfile == null) {
      throw const EconomyException('Sign in to equip items.');
    }
    await economyService.equipItem(myProfile!, item);
    _applyEquipped(item.equipField, item.id);
  }

  /// Removes the equipped item in [item]'s category.
  Future<void> unequipStoreItem(StoreItem item) async {
    if (myProfile == null || item.equipField.isEmpty) return;
    await economyService.unequipField(myProfile!, item.equipField);
    _applyEquipped(item.equipField, '');
  }

  Future<void> saveAvatarPreset(String presetId) async {
    if (myProfile == null) return;
    await phase5Service.saveAvatarPreset(myProfile!.uid, presetId);
    final profile = myProfile!;
    myProfile = profile.copyWith(avatarPreset: presetId);
    me = AppUser(
      id: me.id,
      uid: me.uid,
      name: me.name,
      level: me.level,
      country: me.country,
      bio: me.bio,
      muted: me.muted,
      equippedFrameId: me.equippedFrameId,
      equippedSeatFrameId: me.equippedSeatFrameId,
      equippedMicWaveId: me.equippedMicWaveId,
      equippedVehicleId: me.equippedVehicleId,
      equippedEntryId: me.equippedEntryId,
      avatarPreset: presetId,
      avatarUrl: me.avatarUrl,
    );
    await _syncMyAvatarToRoom();
    notifyListeners();
  }

  /// Push a fresh DP to the current room member doc and patch the
  /// local seat/member lists at once, so the mic seat and chat show
  /// the updated DP immediately instead of the join-time snapshot.
  Future<void> _syncMyAvatarToRoom() async {
    final profile = myProfile;
    if (profile == null || authUid == null) return;
    roomMembers = roomMembers
        .map(
          (member) => member.uid == authUid
              ? _copyMember(
                  member,
                  avatarUrl: profile.avatarUrl,
                  avatarPreset: profile.avatarPreset,
                )
              : member,
        )
        .toList();
    seats = seats
        .map(
          (seat) => seat != null && seat.uid == authUid
              ? seat.copyWith(
                  avatarUrl: profile.avatarUrl,
                  avatarPreset: profile.avatarPreset,
                )
              : seat,
        )
        .toList();
    notifyListeners();
    if (currentRoom != null) {
      _lastAvatarSyncKey =
          '${currentRoom!.id}|${profile.avatarUrl}|${profile.avatarPreset}';
      await _updateMemberFields(authUid!, {
        'avatarUrl': profile.avatarUrl,
        'avatarPreset': profile.avatarPreset,
      });
    }
  }

  Future<void> uploadProfilePhoto(XFile file) async {
    final profile = myProfile;
    if (profile == null) {
      throw const CloudinaryException('Sign in to upload a profile photo.');
    }
    if (avatarUploading) return;
    avatarUploading = true;
    notifyListeners();
    try {
      final url = await cloudinaryService.uploadProfileImage(file, profile.uid);
      await phase5Service.saveAvatarUrl(profile.uid, url);
      myProfile = profile.copyWith(avatarUrl: url);
      me = me.copyWith(avatarUrl: url);
      await _syncMyAvatarToRoom();
    } finally {
      avatarUploading = false;
      notifyListeners();
    }
  }

  Future<void> removeProfilePhoto() async {
    final profile = myProfile;
    if (profile == null || avatarUploading) return;
    avatarUploading = true;
    notifyListeners();
    try {
      await phase5Service.saveAvatarUrl(profile.uid, '');
      myProfile = profile.copyWith(avatarUrl: '');
      me = me.copyWith(avatarUrl: '');
      await _syncMyAvatarToRoom();
    } finally {
      avatarUploading = false;
      notifyListeners();
    }
  }

  List<MapEntry<String, int>> get topContributors {
    final entries = roomContributors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  List<RoomModel> recommendedRooms({int limit = 6}) {
    final exited = lastExitedRoomId == null
        ? null
        : roomById(lastExitedRoomId!);
    final rooms = allRooms.where((r) => r.id != lastExitedRoomId).toList();
    rooms.sort((a, b) {
      int score(RoomModel r) {
        var value = r.online + r.coins ~/ 100;
        if (exited != null && r.category == exited.category) value += 1000;
        if (followingUids.contains(r.hostUid)) value += 700;
        return value;
      }

      return score(b).compareTo(score(a));
    });
    return rooms.take(limit).toList();
  }

  void toggleCpInvite(int userId) {
    if (cpInvites.contains(userId)) {
      cpInvites.remove(userId);
    } else {
      cpInvites.add(userId);
    }
    notifyListeners();
  }

  bool claimGoldBeanCoupon(String id, int amount) => false;

  bool claimWeeklyRankingReward() => false;

  void setOffline(bool v) {
    offline = v;
    notifyListeners();
  }

  void setToggle(String key, bool v) {
    if (key == 'notif') {
      notificationsOn = v;
      if (v) {
        if (authUid != null) pushService.start(authUid!);
      } else {
        pushService.stop();
      }
    }
    if (key == 'sfx') soundOn = v;
    if (key == 'anim') {
      animationsOn = v;
      DecorationAnimations.enabled = v;
    }
    if (key == 'autoplay') autoPlayVideo = v;
    if (key == 'giftEffect') giftEffectOn = v;
    if (key == 'entryEffect') entryEffectOn = v;
    if (key == 'carAnimation') carAnimationAutoPlay = v;
    if (key == 'carAudio') carAudioAutoPlay = v;
    notifyListeners();
    persistSettings();
  }

  void login(String name) {
    me = AppUser(
      id: 0,
      name: name,
      level: 1,
      country: 'PK',
      bio: 'New to Mini Voice Party.',
    );
    notifyListeners();
  }

  void setAuthenticatedProfile(UserProfile profile) {
    myProfile = profile;
    applySettings(profile.settings);
    authUid = profile.uid;
    authEmail = profile.email;
    isGuest = profile.isAnonymous;
    me = AppUser(
      id: int.tryParse(profile.zomeoId) ?? 0,
      name: profile.nickname.isEmpty
          ? 'Mini Voice Party user'
          : profile.nickname,
      level: profile.level,
      country: profile.country,
      bio: profile.bio,
    );
    me = AppUser(
      id: me.id,
      uid: profile.uid,
      name: me.name,
      level: me.level,
      country: me.country,
      bio: me.bio,
      equippedFrameId: profile.equippedFrameId,
      equippedSeatFrameId: profile.equippedSeatFrameId,
      equippedMicWaveId: profile.equippedMicWaveId,
      equippedVehicleId: profile.equippedVehicleId,
      equippedEntryId: profile.equippedEntryId,
      avatarPreset: profile.avatarPreset,
      avatarUrl: profile.avatarUrl,
      vipTier: profile.vipTier.clamp(0, 8),
      svipTier: profile.svipTier.clamp(0, 5),
      goldenId: profile.goldenId,
      zomeoId: profile.zomeoId,
      tags: profile.tags,
    );
    startBackendSync();
    notifyListeners();
    if (!profile.isAnonymous && Firebase.apps.isNotEmpty) {
      // Every user owns a personal room tied to their profile.
      roomService.ensurePersonalRoom(profile).then((_) {}, onError: (_) {});
    }
  }

  /// Room button target: the person's personal room (created on the spot
  /// for the signed-in user), falling back to wherever they are sitting
  /// now (Track) for other users whose personal room does not exist yet.
  Future<RoomModel?> roomButtonTarget(UserProfile target) async {
    if (Firebase.apps.isEmpty) return null;
    if (target.uid == authUid) {
      return roomService.ensurePersonalRoom(target);
    }
    final personal = await roomService.personalRoomOf(target.uid);
    if (personal != null) return personal;
    return roomService.findUserRoom(target.uid);
  }

  void logout() {
    pushService.stop();
    leaveRoom(silent: true);
    stopBackendSync();
    myProfile = null;
    adminUser = null;
    adminLoaded = false;
    _gmRepairAttemptedFor = '';
    appConfig = const AppConfig();
    moderationStatus = null;
    wallet = null;
    _ownWalletReady = false;
    ledgerEntries = [];
    inventoryItems = [];
    hostDays = [];
    receivedGifts = [];
    liveRooms = [];
    followingUids.clear();
    followerUids.clear();
    blockedUids.clear();
    unreadNotifications = 0;
    followCount = 0;
    fansCount = 0;
    friendsCount = 0;
    authUid = null;
    authEmail = '';
    isGuest = false;
    me = AppUser(
      id: 0,
      name: 'Guest',
      level: 6,
      country: 'PK',
      bio: 'New to Mini Voice Party.',
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stopPresenceHeartbeat();
    _roomTimer?.cancel();
    _liveHeartbeat?.cancel();
    voiceService.onStatus = null;
    voiceService.onDiagnostic = null;
    voiceService.onSpeaking = null;
    roomMusicService.onCompleted = null;
    voiceService.dispose();
    roomMusicService.dispose();
    pushService.dispose();
    stopBackendSync();
    super.dispose();
  }
}
