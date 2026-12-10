import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/mock_data.dart';
import '../models/app_user.dart';
import '../models/room_model.dart';
import '../models/gift_model.dart';
import '../models/chat_message.dart';
import '../models/transaction_model.dart';
import '../models/moment_model.dart';
import '../models/mission_model.dart';
import '../models/game_room_model.dart';
import '../models/user_profile.dart';
import '../models/room_member.dart';
import '../services/room_service.dart';
import '../services/social_service.dart';
import 'package:firebase_core/firebase_core.dart';

class AppState extends ChangeNotifier {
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
  StreamSubscription<List<RoomModel>>? _roomsSub;
  StreamSubscription<Set<String>>? _followingSub;
  StreamSubscription<Set<String>>? _followersSub;
  StreamSubscription<List<RoomMember>>? _membersSub;
  StreamSubscription<List<ChatMessage>>? _messagesSub;
  String homeCountry = 'Hot';
  int bannerIndex = 0;
  String gameTab = 'Game center';
  int winGolds = 0;
  List<MomentModel> moments = MockData.moments();
  final List<GameRoomModel> gameRooms = MockData.gameRooms();
  int coins = 1200;
  int beans = 5400;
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
  final Set<String> ownedStoreItems = {};
  final List<String> roomAdmins = ['Hira', 'Zayn'];
  bool familyJoined = true;
  bool familyCheckedIn = false;
  int familyPoints = 982400;
  int familyBgIndex = 0;
  bool clanSummoned = false;
  final List<Map<String, String>> teamMessages = [];
  final Set<int> cpInvites = {};
  String? lastExitedRoomId;
  Map<int, int> roomContributors = {};
  bool gameChestClaimed = false;
  final Set<String> joinedCommunities = {'Urdu Poetry'};
  final Set<String> claimedCoupons = {};
  bool weeklyRankingRewardClaimed = false;
  String language = 'English';
  String homeTab = 'Popular';
  String homeCategory = 'All';
  bool homeLoading = false;
  String rankTab = 'Wealth';
  String rankPeriod = 'Weekly';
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
  final List<TransactionModel> transactions = MockData.transactions();
  final List<Map<String, dynamic>> withdrawals = [
    {'amount': 2000, 'method': 'JazzCash', 'status': 'Paid', 'date': '05 Nov'},
  ];
  List<MissionModel> missions = MockData.missions();
  final Set<int> following = {2, 5};
  final Set<int> blocked = {};
  final Set<String> unlockedRooms = {};
  final List<int> requests = [9, 10];
  final Map<int, List<ChatMessage>> threads = {
    1: [
      ChatMessage(
        sender: 'Hira',
        text: 'Salaam! Did you catch the ghazal tonight?',
      ),
    ],
    2: [ChatMessage(sender: 'Zayn', text: 'Come by Midnight Lounge later.')],
    5: [ChatMessage(sender: 'Sana', text: 'Study room at 9?')],
  };
  final Map<int, String> lastMessages = {
    1: 'Salaam! Did you catch the ghazal tonight?',
    2: 'Come by Midnight Lounge later.',
    3: 'Say hi to Maya',
    5: 'Study room at 9?',
  };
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

  void addTransaction(String label, int amount) {
    transactions.insert(
      0,
      TransactionModel(label: label, amount: amount, date: 'Just now'),
    );
    notifyListeners();
  }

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

  void toggleMomentLike(int index) {
    final m = moments[index];
    m.liked = !m.liked;
    moments[index] = MomentModel(
      userId: m.userId,
      text: m.text,
      timeAgo: m.timeAgo,
      likes: m.likes + (m.liked ? 1 : -1),
      comments: m.comments,
      hasImage: m.hasImage,
      imageColors: m.imageColors,
      liked: m.liked,
    );
    notifyListeners();
  }

  void addMomentComment(int index) {
    final m = moments[index];
    moments[index] = MomentModel(
      userId: m.userId,
      text: m.text,
      timeAgo: m.timeAgo,
      likes: m.likes,
      comments: m.comments + 1,
      hasImage: m.hasImage,
      imageColors: m.imageColors,
      liked: m.liked,
    );
    notifyListeners();
  }

  void addMoment(String text) {
    moments.insert(
      0,
      MomentModel(
        userId: 0,
        text: text,
        timeAgo: 'Just now',
        likes: 0,
        comments: 0,
      ),
    );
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
  }

  void stopBackendSync() {
    _roomsSub?.cancel();
    _followingSub?.cancel();
    _followersSub?.cancel();
    _membersSub?.cancel();
    _messagesSub?.cancel();
    _roomsSub = null;
    _followingSub = null;
    _followersSub = null;
    _membersSub = null;
    _messagesSub = null;
  }

  Future<void> toggleFollowUid(String targetUid) async {
    if (authUid == null || targetUid.isEmpty || targetUid == authUid) return;
    try {
      if (followingUids.contains(targetUid)) {
        await socialService.unfollow(authUid!, targetUid);
      } else {
        await socialService.follow(authUid!, targetUid);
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
    if (currentRoom != null && currentRoom!.id == room.id) {
      roomMinimised = false;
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
    announcement = room.hostUid == authUid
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
      if (currentRoom?.id != room.id) return;
      _membersSub?.cancel();
      _messagesSub?.cancel();
      _membersSub = roomService
          .membersStream(room.id)
          .listen(
            (members) {
              if (currentRoom?.id != room.id) return;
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
                  );
                }
                if (member.uid == authUid) {
                  micIndex = member.seatIndex;
                  muted = member.muted;
                  me.muted = member.muted;
                }
              }
              seats = nextSeats;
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
      }
    }
    notifyListeners();
  }

  void leaveRoom({bool silent = false}) {
    final leaving = currentRoom;
    if (leaving != null) lastExitedRoomId = leaving.id;
    _roomTimer?.cancel();
    _roomTimer = null;
    _membersSub?.cancel();
    _messagesSub?.cancel();
    _membersSub = null;
    _messagesSub = null;
    currentRoom = null;
    roomMembers = [];
    inRoom = false;
    roomMinimised = false;
    micIndex = -1;
    if (leaving != null &&
        leaving.isReal &&
        authUid != null &&
        Firebase.apps.isNotEmpty) {
      roomService.leaveRoom(leaving.id, authUid!).catchError((Object error) {
        backendError = 'Leave room update failed.';
      });
    }
    if (!silent) notifyListeners();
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

  void takeSeat(int index) {
    if (currentRoom == null || seats[index] != null || seatLocked[index])
      return;
    if (micIndex >= 0) seats[micIndex] = null;
    seats[index] = me;
    micIndex = index;
    muted = false;
    me.muted = false;
    _syncSeat(index, false);
    notifyListeners();
  }

  void leaveMic() {
    if (micIndex < 0) return;
    seats[micIndex] = null;
    micIndex = -1;
    muted = true;
    _syncSeat(-1, true);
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
          .sendMessage(roomId: room.id, sender: myProfile!, text: text)
          .catchError((Object error) {
            backendError = 'Message could not send.';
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

  bool sendGift(int targetId) {
    if (selectedGiftIndex == null) return false;
    final gift = gifts[selectedGiftIndex!];
    final total = gift.price * giftQuantity;
    if (total > coins) return false;
    coins -= total;
    xp += total;
    while (xp >= me.level * 100) {
      xp -= me.level * 100;
      me = AppUser(
        id: me.id,
        name: me.name,
        level: me.level + 1,
        country: me.country,
        bio: me.bio,
      );
    }
    addTransaction('Gift: ${gift.name} x$giftQuantity', -total);
    roomContributors[0] = (roomContributors[0] ?? 0) + total;
    final mi = missions.indexWhere((m) => m.title == 'Send a gift');
    if (mi >= 0) missions[mi] = missions[mi].copyWith(progress: 1);
    if (currentRoom != null) {
      roomChat.add(
        ChatMessage(
          sender: me.name,
          text:
              'sent ${gift.name} x$giftQuantity to ${userById(targetId).name}',
          isGift: true,
        ),
      );
    }
    giftFlyText = '${gift.name} x$giftQuantity';
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      giftFlyText = null;
      notifyListeners();
    });
    return true;
  }

  void claimTreasureBox() {
    if (boxSeconds > 0 || currentRoom == null) return;
    boxSeconds = 60;
    coins += 50;
    addTransaction('Treasure box', 50);
    giftFlyText = '+50 coins';
    notifyListeners();
    Future.delayed(const Duration(seconds: 2), () {
      giftFlyText = null;
      notifyListeners();
    });
  }

  void recharge(int packIndex) {
    final pack = MockData.packs()[packIndex];
    coins += pack.coins;
    addTransaction('Recharge', pack.coins);
    notifyListeners();
  }

  void checkIn() {
    if (checkedInToday) return;
    checkedInToday = true;
    checkInDays = checkInDays < 7 ? checkInDays + 1 : 7;
    final reward = 10 + checkInDays * 5;
    coins += reward;
    addTransaction('Check-in reward', reward);
    notifyListeners();
  }

  void claimMission(int index) {
    final m = missions[index];
    if (m.claimed || m.progress < m.target) return;
    missions[index] = m.copyWith(claimed: true);
    coins += m.reward;
    addTransaction('Mission reward', m.reward);
    notifyListeners();
  }

  void withdraw(int amount, String method) {
    if (amount <= 0 || amount > beans) return;
    beans -= amount;
    withdrawals.insert(0, {
      'amount': amount,
      'method': method,
      'status': 'Pending',
      'date': 'Today',
    });
    notifyListeners();
  }

  void buyVip(int tier) {
    const costs = [3000, 8000, 20000];
    if (vip == tier || coins < costs[tier - 1]) return;
    coins -= costs[tier - 1];
    vip = tier;
    addTransaction(
      'VIP ${['Bronze', 'Silver', 'Gold'][tier - 1]}',
      -costs[tier - 1],
    );
    notifyListeners();
  }

  void acceptRequest(int id) {
    requests.remove(id);
    threads.putIfAbsent(
      id,
      () => [
        ChatMessage(
          sender: userById(id).name,
          text: 'Hi! Thanks for accepting.',
        ),
      ],
    );
    lastMessages[id] = 'Hi! Thanks for accepting.';
    notifyListeners();
  }

  void declineRequest(int id) {
    requests.remove(id);
    notifyListeners();
  }

  void sendThreadMessage(int id, String text) {
    if (text.trim().isEmpty) return;
    threads.putIfAbsent(id, () => []);
    threads[id]!.add(
      ChatMessage(sender: me.name, text: text.trim(), isMe: true),
    );
    lastMessages[id] = text.trim();
    notifyListeners();
    final reply = [
      'Haha nice!',
      'Tell me more.',
      'See you in the room later.',
    ][_random.nextInt(3)];
    Future.delayed(const Duration(milliseconds: 900), () {
      threads[id]!.add(ChatMessage(sender: userById(id).name, text: reply));
      notifyListeners();
    });
  }

  void blockUser(int id) {
    blocked.add(id);
    following.remove(id);
    notifyListeners();
  }

  void unblockUser(int id) {
    blocked.remove(id);
    notifyListeners();
  }

  void updateProfile(String name, String bio) {
    me = AppUser(
      id: me.id,
      name: name,
      level: me.level,
      country: me.country,
      bio: bio,
    );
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
    coins += 20;
    addTransaction('Lucky Bag', 20);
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

  bool buyStoreItem(String name, int price, bool perDay) {
    if (price > coins) return false;
    coins -= price;
    ownedStoreItems.add(name);
    addTransaction(perDay ? '$name rented' : '$name bought', -price);
    return true;
  }

  List<MapEntry<int, int>> get topContributors {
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

  bool checkInFamily() {
    if (!familyJoined || familyCheckedIn) return false;
    familyCheckedIn = true;
    familyPoints += 100;
    notifyListeners();
    return true;
  }

  void toggleFamilyMembership() {
    familyJoined = !familyJoined;
    if (!familyJoined) {
      familyCheckedIn = false;
      clanSummoned = false;
    }
    notifyListeners();
  }

  void setFamilyBackground(int index) {
    familyBgIndex = index;
    notifyListeners();
  }

  bool summonClan() {
    if (!familyJoined || clanSummoned) return false;
    clanSummoned = true;
    familyPoints += 50;
    notifyListeners();
    return true;
  }

  void sendTeamMessage(String team, String text) {
    if (text.trim().isEmpty) return;
    teamMessages.insert(0, {
      'team': team,
      'text': text.trim(),
      'time': 'Just now',
    });
    notifyListeners();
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

  void toggleCommunity(String name) {
    if (joinedCommunities.contains(name)) {
      joinedCommunities.remove(name);
    } else {
      joinedCommunities.add(name);
    }
    notifyListeners();
  }

  bool claimGoldBeanCoupon(String id, int amount) {
    if (claimedCoupons.contains(id)) return false;
    claimedCoupons.add(id);
    beans += amount;
    addTransaction('Gold Bean coupon', amount);
    notifyListeners();
    return true;
  }

  bool claimWeeklyRankingReward() {
    if (weeklyRankingRewardClaimed) return false;
    weeklyRankingRewardClaimed = true;
    coins += 500;
    addTransaction('Weekly ranking reward', 500);
    notifyListeners();
    return true;
  }

  void setOffline(bool v) {
    offline = v;
    notifyListeners();
  }

  void setToggle(String key, bool v) {
    if (key == 'notif') notificationsOn = v;
    if (key == 'sfx') soundOn = v;
    if (key == 'anim') animationsOn = v;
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
    );
    startBackendSync();
    notifyListeners();
  }

  void logout() {
    leaveRoom(silent: true);
    stopBackendSync();
    myProfile = null;
    liveRooms = [];
    followingUids.clear();
    followerUids.clear();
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
    _roomTimer?.cancel();
    stopBackendSync();
    super.dispose();
  }
}
