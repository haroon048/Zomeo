import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/mock_data.dart';
import '../models/app_user.dart';
import '../models/room_model.dart';
import '../models/gift_model.dart';
import '../models/chat_message.dart';
import '../models/transaction_model.dart';
import '../models/mission_model.dart';
import '../models/game_room_model.dart';
import '../models/user_profile.dart';
import '../models/room_member.dart';
import '../models/blocked_user.dart';
import '../models/store_item.dart';
import '../models/wallet_model.dart';
import '../models/admin_user.dart';
import '../models/moderation_status.dart';
import '../models/host_stats.dart';
import '../services/room_service.dart';
import '../services/social_service.dart';
import '../services/phase2_service.dart';
import '../services/voice_service.dart';
import '../services/economy_service.dart';
import '../services/phase5_service.dart';
import '../services/push_service.dart';
import '../services/host_stats_service.dart';
import '../widgets/decoration_frame.dart';
import '../services/cloudinary_service.dart';
import '../services/error_text.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';

class AppState extends ChangeNotifier {
  AppState() {
    voiceService.onStatus = (status, error) {
      if (_disposed) return;
      voiceStatus = status;
      voiceError = error;
      notifyListeners();
    };
    voiceService.onSpeaking = (uids) {
      if (_disposed) return;
      speakingUids = uids;
      notifyListeners();
    };
  }

  bool _disposed = false;

  AppUser me = AppUser(
    id: 62933717,
    name: 'Haroon',
    level: 6,
    country: 'PK',
    bio: 'New to Zomeo.',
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
  List<RoomMember> roomMembers = [];
  final RoomService roomService = RoomService();
  final SocialService socialService = SocialService();
  final Phase2Service phase2Service = Phase2Service();
  final VoiceService voiceService = VoiceService();
  final EconomyService economyService = EconomyService();
  final Phase5Service phase5Service = Phase5Service();
  final PushService pushService = PushService();
  final CloudinaryService cloudinaryService = CloudinaryService();
  final HostStatsService hostStatsService = HostStatsService();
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

  int get validDaysThisWeek =>
      HostStatsCalc.validDaysInWeek(hostDays, DateTime.now().toUtc()) +
      (isLiveSeated &&
              !hostDays.any(
                (d) =>
                    d.dateKey ==
                        HostStatsCalc.pktDateKey(DateTime.now().toUtc()) &&
                    d.liveSeconds > 0,
              )
          ? 1
          : 0);
  HostGiftSummary get hostGiftSummary =>
      HostStatsCalc.summarizeGifts(receivedGifts, DateTime.now().toUtc());
  bool avatarUploading = false;
  AdminUser? adminUser;
  ModerationStatus? moderationStatus;
  bool get isAdmin => adminUser?.isAdmin ?? false;
  bool get isSuspended => moderationStatus?.isSuspended ?? false;
  String get suspensionMessage => moderationStatus?.message ?? '';
  WalletModel? wallet;
  List<LedgerEntry> ledgerEntries = [];
  List<InventoryItem> inventoryItems = [];
  String? walletError;
  VoiceStatus voiceStatus = VoiceStatus.idle;
  String? voiceError;
  Set<String> speakingUids = {};
  StreamSubscription<List<RoomModel>>? _roomsSub;
  StreamSubscription<Set<String>>? _followingSub;
  StreamSubscription<Set<String>>? _followersSub;
  StreamSubscription<int>? _notificationsSub;
  StreamSubscription<List<BlockedUser>>? _blockedSub;
  StreamSubscription<List<RoomMember>>? _membersSub;
  StreamSubscription<List<ChatMessage>>? _messagesSub;
  StreamSubscription<WalletModel?>? _walletSub;
  StreamSubscription<List<LedgerEntry>>? _ledgerSub;
  StreamSubscription<List<InventoryItem>>? _inventorySub;
  StreamSubscription<AdminUser?>? _adminSub;
  StreamSubscription<ModerationStatus>? _moderationSub;
  StreamSubscription<List<HostDayStats>>? _hostDaysSub;
  StreamSubscription<List<GiftReceipt>>? _receivedGiftsSub;
  String homeCountry = 'Hot';
  int bannerIndex = 0;
  String gameTab = 'Game center';
  int winGolds = 0;
  final List<GameRoomModel> gameRooms = MockData.gameRooms();
  int get coins => wallet?.coins ?? 0;
  int get beans => wallet?.beans ?? 0;
  int xp = 420;
  int vip = 0;
  String hostStatus = 'active';
  int checkInDays = 2;
  bool checkedInToday = false;
  bool offline = false;
  bool notificationsOn = true;
  bool soundOn = true;
  bool animationsOn = true;
  bool showOnline = true;
  bool allowMessages = true;
  bool showVisitors = true;
  bool autoPlayVideo = true;
  bool giftEffectOn = true;
  bool entryEffectOn = true;
  bool luckyBagClaimed = false;
  Set<String> get ownedStoreItems => inventoryItems
      .where((item) => item.isActive)
      .map((item) => item.itemId)
      .toSet();
  final List<String> roomAdmins = ['Hira', 'Zayn'];
  final Set<int> cpInvites = {};
  String? lastExitedRoomId;
  Map<String, int> roomContributors = {};
  bool gameChestClaimed = false;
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
  int agencyBeans = 50000;
  final List<AppUser> users = MockData.users();
  final List<RoomModel> baseRooms = MockData.rooms();
  final List<RoomModel> myRooms = [];
  final List<GiftModel> gifts = MockData.gifts();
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
  final List<Map<String, dynamic>> withdrawals = [
    {'amount': 2000, 'method': 'JazzCash', 'status': 'Paid', 'date': '05 Nov'},
  ];
  List<MissionModel> missions = MockData.missions();
  final Set<int> following = {2, 5};
  final Set<String> blockedUids = {};
  int unreadNotifications = 0;
  final Set<String> unlockedRooms = {};
  RoomModel? currentRoom;
  List<AppUser?> seats = List.filled(12, null);
  List<bool> seatLocked = List.filled(12, false);
  int micIndex = -1;
  bool muted = true;
  bool roomLocked = false;
  int roomBg = 0;
  String announcement = '';
  int boxSeconds = 45;
  int extraOnline = 0;
  List<ChatMessage> roomChat = [];
  bool inRoom = false;
  bool roomMinimised = false;
  String? giftFlyText;
  Timer? _roomTimer;
  int _tick = 0;
  final Random _random = Random();
  AppUser userById(int id) {
    if (id == 0) return me;
    return users.firstWhere((u) => u.id == id, orElse: () => users.first);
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
    homeTab = tab;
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
    bannerIndex = (bannerIndex + 1) % MockData.promoBanners.length;
    notifyListeners();
  }

  void setGameTab(String v) {
    gameTab = v;
    notifyListeners();
  }

  List<RoomModel> homeRoomList() {
    var all = allRooms;
    if (homeTab == 'Video') {
      all = all.where((r) => r.isVideo).toList();
    }
    if (homeCountry == 'Hot') return all;
    final code =
        {
          'Pakistan': 'PK',
          'UAE': 'AE',
          'Saudi Arabia': 'SA',
          'Afghanistan': 'AF',
        }[homeCountry] ??
        '';
    return all.where((r) => r.country == code).toList();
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
    language = v;
    notifyListeners();
  }

  void setAgencyBeans(int v) {
    agencyBeans = v;
    notifyListeners();
  }

  List<RoomModel> filteredRooms() {
    return allRooms.where((r) {
      if (homeCategory != 'All' && r.category != homeCategory) return false;
      if (homeTab == 'Following' && !followingUids.contains(r.hostUid))
        return false;
      if (homeTab == 'New' && r.online >= 700) return false;
      return true;
    }).toList();
  }

  void startBackendSync() {
    if (authUid == null || myProfile == null || Firebase.apps.isEmpty) return;
    _roomsSub?.cancel();
    _followingSub?.cancel();
    _followersSub?.cancel();
    _notificationsSub?.cancel();
    _blockedSub?.cancel();
    roomsLoading = true;
    roomsError = null;
    _roomsSub = roomService.roomsStream().listen(
      (rooms) {
        liveRooms = rooms;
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
            'Rooms could not load. Check internet and Firestore rules.';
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
    economyService.ensureWallet(myProfile!).catchError((Object error) {
      walletError =
          'Wallet could not load. Check internet and Firestore rules.';
      notifyListeners();
    });
    _walletSub = economyService
        .walletStream(authUid!)
        .listen(
          (value) {
            wallet = value;
            walletError = null;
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
            notifyListeners();
          },
          onError: (Object error) {
            walletError = 'Inventory could not load.';
            notifyListeners();
          },
        );
    _adminSub?.cancel();
    _moderationSub?.cancel();
    _adminSub = phase5Service
        .adminStream(authUid!)
        .listen(
          (value) {
            adminUser = value;
            notifyListeners();
          },
          onError: (Object error) {
            adminUser = null;
            notifyListeners();
          },
        );
    _moderationSub = phase5Service.moderationStream(authUid!).listen((value) {
      moderationStatus = value;
      if (value.isSuspended && inRoom) {
        leaveRoom(silent: true);
        backendError = value.message;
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
    pushService.start(authUid!);
  }

  void stopBackendSync() {
    _roomsSub?.cancel();
    _followingSub?.cancel();
    _followersSub?.cancel();
    _notificationsSub?.cancel();
    _blockedSub?.cancel();
    _walletSub?.cancel();
    _ledgerSub?.cancel();
    _inventorySub?.cancel();
    _adminSub?.cancel();
    _moderationSub?.cancel();
    _hostDaysSub?.cancel();
    _receivedGiftsSub?.cancel();
    _membersSub?.cancel();
    _messagesSub?.cancel();
    _roomsSub = null;
    _followingSub = null;
    _followersSub = null;
    _notificationsSub = null;
    _blockedSub = null;
    _walletSub = null;
    _ledgerSub = null;
    _inventorySub = null;
    _adminSub = null;
    _moderationSub = null;
    _hostDaysSub = null;
    _receivedGiftsSub = null;
    _membersSub = null;
    _messagesSub = null;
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
    currentRoom = room;
    seats = List.filled(12, null);
    seatLocked = List<bool>.generate(
      12,
      (index) => index < room.seatLocks.length && room.seatLocks[index],
    );
    micIndex = -1;
    muted = true;
    roomLocked = room.locked;
    roomBg = room.themeIndex;
    boxSeconds = 45;
    luckyBagClaimed = false;
    extraOnline = 0;
    _tick = 0;
    roomMembers = [];
    announcement = room.announcement.isNotEmpty
        ? room.announcement
        : room.hostUid == authUid
        ? 'Welcome! Tell people what your room is about.'
        : 'Be kind. No spam. Enjoy the voice.';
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
    notifyListeners();
    _joinRealRoom(room);
  }

  Future<void> _joinRealRoom(RoomModel room) async {
    if (!room.isReal || myProfile == null || Firebase.apps.isEmpty) return;
    try {
      await roomService.joinRoom(room, myProfile!);
      if (currentRoom?.id != room.id) {
        await roomService.leaveRoom(room.id, authUid!);
        return;
      }
      await voiceService.start(room.id, authUid!);
      _membersSub?.cancel();
      _messagesSub?.cancel();
      _membersSub = roomService
          .membersStream(room.id)
          .listen(
            (members) {
              if (currentRoom?.id != room.id) return;
              if (authUid != null &&
                  members.isNotEmpty &&
                  !members.any((member) => member.uid == authUid)) {
                backendError = 'You were removed from this room.';
                leaveRoom();
                return;
              }
              roomMembers = members;
              final nextSeats = List<AppUser?>.filled(12, null);
              for (final member in members) {
                if (member.seatIndex >= 0 && member.seatIndex < 12) {
                  nextSeats[member.seatIndex] = AppUser(
                    id: member.uid.hashCode.abs() % 100000,
                    uid: member.uid,
                    name: member.nickname,
                    level: member.level,
                    country: member.country,
                    bio: '',
                    muted: member.muted,
                    equippedFrameId: member.equippedFrameId,
                    equippedSeatFrameId: member.equippedSeatFrameId,
                    equippedMicWaveId: member.equippedMicWaveId,
                    equippedVehicleId: member.equippedVehicleId,
                    avatarUrl: member.avatarUrl,
                    avatarPreset: member.avatarPreset,
                  );
                }
                if (member.uid == authUid) {
                  micIndex = member.seatIndex;
                  muted = member.muted;
                  me.muted = member.muted;
                }
              }
              seats = nextSeats;
              voiceService.updateMembers(
                members,
                localSeated: micIndex >= 0,
                localMuted: muted,
              );
              final latest = roomById(room.id);
              if (latest != null) {
                seatLocked = List<bool>.generate(
                  12,
                  (index) =>
                      index < latest.seatLocks.length &&
                      latest.seatLocks[index],
                );
              }
              notifyListeners();
            },
            onError: (Object error) {
              backendError = 'Room members could not load.';
              notifyListeners();
            },
          );
      _messagesSub = roomService
          .messagesStream(room.id, authUid ?? '')
          .listen(
            (messages) {
              if (currentRoom?.id != room.id) return;
              roomChat = [
                ChatMessage(
                  sender: '',
                  text: 'Welcome to ${room.title}. Be kind and keep it clean.',
                  isSystem: true,
                ),
                ...messages,
              ];
              notifyListeners();
            },
            onError: (Object error) {
              backendError = 'Room chat could not load.';
              notifyListeners();
            },
          );
      backendError = null;
      notifyListeners();
    } catch (_) {
      backendError = 'Could not join room. Check internet and Firestore rules.';
      notifyListeners();
    }
  }

  void _roomTick() {
    if (currentRoom == null) return;
    _syncLiveSession();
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
    if (leaving != null) lastExitedRoomId = leaving.id;
    _roomTimer?.cancel();
    _roomTimer = null;
    _membersSub?.cancel();
    _messagesSub?.cancel();
    _membersSub = null;
    _messagesSub = null;
    voiceStatus = VoiceStatus.idle;
    voiceError = null;
    speakingUids = {};
    if (currentRoom?.id == leaving?.id) {
      currentRoom = null;
      roomMembers = [];
      inRoom = false;
      roomMinimised = false;
      micIndex = -1;
    }
    await _stopLiveSession();
    await voiceService.stop();
    if (leaving != null &&
        leaving.isReal &&
        authUid != null &&
        Firebase.apps.isNotEmpty) {
      try {
        await roomService.leaveRoom(leaving.id, authUid!);
      } catch (_) {
        backendError = 'Leave room update failed.';
      }
    }
    if (!silent && !_disposed) notifyListeners();
  }

  void _syncLiveSession() {
    if (micIndex >= 0 && inRoom && authUid != null && !isGuest) {
      if (_liveSessionStart == null) {
        _liveSessionStart = DateTime.now();
        _liveCheckpoint = _liveSessionStart;
        _liveHeartbeat?.cancel();
        _liveHeartbeat = Timer.periodic(
          const Duration(seconds: 30),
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

  void _syncSeat(int seatIndex, bool isMuted, {String? uid}) {
    final room = currentRoom;
    final targetUid = uid ?? authUid;
    if (room == null ||
        !room.isReal ||
        targetUid == null ||
        Firebase.apps.isEmpty) {
      return;
    }
    roomService
        .updateSeat(
          roomId: room.id,
          uid: targetUid,
          seatIndex: seatIndex,
          muted: isMuted,
        )
        .catchError((Object error) {
          backendError = 'Seat update failed.';
          notifyListeners();
        });
  }

  Future<bool> _updateVoice({
    required bool localSeated,
    required bool localMuted,
  }) {
    final uid = authUid;
    if (uid == null || currentRoom == null || !currentRoom!.isReal) {
      return Future.value(true);
    }
    final members = roomMembers
        .map(
          (member) => member.uid == uid
              ? RoomMember(
                  uid: member.uid,
                  nickname: member.nickname,
                  country: member.country,
                  level: member.level,
                  role: member.role,
                  seatIndex: localSeated ? micIndex : -1,
                  muted: localMuted,
                  online: true,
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
    );
  }

  void takeSeat(int index) {
    if (currentRoom == null || seats[index] != null || seatLocked[index])
      return;
    if (micIndex >= 0) seats[micIndex] = null;
    seats[index] = me;
    micIndex = index;
    muted = false;
    me.muted = false;
    _syncSeat(index, false);
    _updateVoice(localSeated: true, localMuted: false).then((ok) {
      if (!ok && micIndex == index) {
        seats[index] = null;
        micIndex = -1;
        muted = true;
        me.muted = true;
        _syncSeat(-1, true);
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void leaveMic() {
    if (micIndex < 0) return;
    seats[micIndex] = null;
    micIndex = -1;
    muted = true;
    me.muted = true;
    _syncSeat(-1, true);
    _updateVoice(localSeated: false, localMuted: true);
    notifyListeners();
  }

  void toggleMic() {
    if (micIndex < 0) {
      final free = seats
          .asMap()
          .entries
          .where((e) => e.value == null && !seatLocked[e.key])
          .map((e) => e.key)
          .toList();
      if (free.isEmpty) return;
      takeSeat(free.first);
      return;
    }
    muted = !muted;
    me.muted = muted;
    _syncSeat(micIndex, muted);
    voiceService.setMuted(muted);
    if (!muted) {
      _updateVoice(localSeated: true, localMuted: false);
    }
    notifyListeners();
  }

  void toggleSeatLock(int index) {
    final occupant = seats[index];
    seatLocked[index] = !seatLocked[index];
    if (seatLocked[index]) {
      if (micIndex == index) {
        micIndex = -1;
        muted = true;
      }
      seats[index] = null;
      if (occupant != null && occupant.uid.isNotEmpty) {
        _syncSeat(-1, true, uid: occupant.uid);
      }
    }
    final room = currentRoom;
    if (room != null &&
        room.isReal &&
        room.hostUid == authUid &&
        Firebase.apps.isNotEmpty) {
      roomService.updateSeatLocks(room.id, seatLocked).catchError((
        Object error,
      ) {
        backendError = 'Seat lock update failed.';
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void toggleMuteUser(int index) {
    final u = seats[index];
    if (u == null) return;
    u.muted = !u.muted;
    if (u.uid.isNotEmpty) _syncSeat(index, u.muted, uid: u.uid);
    notifyListeners();
  }

  void kickFromSeat(int index) {
    final occupant = seats[index];
    if (micIndex == index) {
      micIndex = -1;
      muted = true;
    }
    seats[index] = null;
    if (occupant != null && occupant.uid.isNotEmpty) {
      _syncSeat(-1, true, uid: occupant.uid);
    }
    notifyListeners();
  }

  void sendRoomChat(String text) {
    if (text.trim().isEmpty || currentRoom == null) return;
    final room = currentRoom!;
    if (room.isReal && myProfile != null && Firebase.apps.isNotEmpty) {
      roomService
          .sendMessage(
            roomId: room.id,
            sender: myProfile!,
            text: text,
            hostUid: room.hostUid,
          )
          .catchError((Object error) {
            backendError = friendlyErrorText('Message could not send', error);
            notifyListeners();
          });
      return;
    }
    roomChat.add(ChatMessage(sender: me.name, text: text.trim(), isMe: true));
    notifyListeners();
  }

  void addRoomChat(ChatMessage m) {
    roomChat.add(m);
    notifyListeners();
  }

  Future<void> sendGiftTo({
    required String recipientUid,
    required String recipientName,
  }) async {
    if (selectedGiftIndex == null) {
      throw const EconomyException('Choose a gift first.');
    }
    if (myProfile == null || currentRoom == null) {
      throw const EconomyException('Join a room to send a gift.');
    }
    final gift = gifts[selectedGiftIndex!];
    final total = gift.price * giftQuantity;
    final key =
        '${authUid}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 30)}';
    await economyService.sendGift(
      sender: myProfile!,
      recipientUid: recipientUid,
      recipientName: recipientName,
      room: currentRoom!,
      gift: gift,
      quantity: giftQuantity,
      idempotencyKey: key,
    );
    roomContributors[authUid!] = (roomContributors[authUid!] ?? 0) + total;
    final mi = missions.indexWhere((m) => m.title == 'Send a gift');
    if (mi >= 0) missions[mi] = missions[mi].copyWith(progress: 1);
    giftFlyText = '${gift.name} x$giftQuantity';
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      giftFlyText = null;
      notifyListeners();
    });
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

  void buyVip(int tier) {}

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

  void clearRoomChat() {
    if (currentRoom?.isReal == true) {
      roomChat = roomChat.where((message) => message.isSystem).toList();
    } else {
      roomChat.clear();
    }
    notifyListeners();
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
    notifyListeners();
  }

  void addRoomAdmin(String name) {
    if (!roomAdmins.contains(name)) roomAdmins.add(name);
    notifyListeners();
  }

  void removeRoomAdmin(String name) {
    roomAdmins.remove(name);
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
    notifyListeners();
  }

  Future<void> equipStoreItem(StoreItem item) async {
    if (myProfile == null) {
      throw const EconomyException('Sign in to equip items.');
    }
    await economyService.equipItem(myProfile!, item);
    final profile = myProfile!;
    myProfile = UserProfile(
      uid: profile.uid,
      email: profile.email,
      nickname: profile.nickname,
      gender: profile.gender,
      country: profile.country,
      level: profile.level,
      bio: profile.bio,
      isAnonymous: profile.isAnonymous,
      avatarUrl: profile.avatarUrl,
      familyId: profile.familyId,
      equippedFrameId: item.equipField == 'equippedFrameId'
          ? item.id
          : profile.equippedFrameId,
      equippedSeatFrameId: item.equipField == 'equippedSeatFrameId'
          ? item.id
          : profile.equippedSeatFrameId,
      equippedMicWaveId: item.equipField == 'equippedMicWaveId'
          ? item.id
          : profile.equippedMicWaveId,
      equippedVehicleId: item.equipField == 'equippedVehicleId'
          ? item.id
          : profile.equippedVehicleId,
      avatarPreset: profile.avatarPreset,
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
      avatarPreset: myProfile!.avatarPreset,
      avatarUrl: myProfile!.avatarUrl,
    );
    notifyListeners();
  }

  Future<void> saveAvatarPreset(String presetId) async {
    if (myProfile == null) return;
    await phase5Service.saveAvatarPreset(myProfile!.uid, presetId);
    final profile = myProfile!;
    myProfile = UserProfile(
      uid: profile.uid,
      email: profile.email,
      nickname: profile.nickname,
      gender: profile.gender,
      country: profile.country,
      level: profile.level,
      bio: profile.bio,
      isAnonymous: profile.isAnonymous,
      avatarUrl: profile.avatarUrl,
      familyId: profile.familyId,
      equippedFrameId: profile.equippedFrameId,
      equippedSeatFrameId: profile.equippedSeatFrameId,
      equippedMicWaveId: profile.equippedMicWaveId,
      equippedVehicleId: profile.equippedVehicleId,
      avatarPreset: presetId,
    );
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
      avatarPreset: presetId,
      avatarUrl: me.avatarUrl,
    );
    notifyListeners();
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
        if (r.isVideo) value += 150;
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

  bool claimGameChest() {
    if (gameChestClaimed) return false;
    gameChestClaimed = true;
    winGolds += 100;
    notifyListeners();
    return true;
  }

  bool claimGoldBeanCoupon(String id, int amount) => false;

  bool claimWeeklyRankingReward() => false;

  void setOffline(bool v) {
    offline = v;
    notifyListeners();
  }

  void setToggle(String key, bool v) {
    if (key == 'notif') notificationsOn = v;
    if (key == 'sfx') soundOn = v;
    if (key == 'anim') {
      animationsOn = v;
      DecorationAnimations.enabled = v;
    }
    if (key == 'autoplay') autoPlayVideo = v;
    if (key == 'giftEffect') giftEffectOn = v;
    if (key == 'entryEffect') entryEffectOn = v;
    notifyListeners();
  }

  void login(String name) {
    me = AppUser(
      id: 62933717,
      name: name,
      level: 6,
      country: 'PK',
      bio: 'New to Zomeo.',
    );
    notifyListeners();
  }

  void setAuthenticatedProfile(UserProfile profile) {
    myProfile = profile;
    authUid = profile.uid;
    authEmail = profile.email;
    isGuest = profile.isAnonymous;
    me = AppUser(
      id: 62933717,
      name: profile.nickname.isEmpty ? 'Zomeo user' : profile.nickname,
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
      avatarPreset: profile.avatarPreset,
      avatarUrl: profile.avatarUrl,
    );
    startBackendSync();
    notifyListeners();
  }

  void logout() {
    pushService.stop();
    leaveRoom(silent: true);
    stopBackendSync();
    myProfile = null;
    adminUser = null;
    moderationStatus = null;
    wallet = null;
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
      bio: 'New to Zomeo.',
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _roomTimer?.cancel();
    _liveHeartbeat?.cancel();
    voiceService.onStatus = null;
    voiceService.onSpeaking = null;
    voiceService.dispose();
    pushService.dispose();
    stopBackendSync();
    super.dispose();
  }
}
