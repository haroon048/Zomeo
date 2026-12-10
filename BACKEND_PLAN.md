# Zomeo Backend Plan

Date: 2026-12-10

## Already done

- Firebase project: `zomeo-523c2` on Spark plan, $0, no billing.
- Android app registered: `com.zomeo.app`.
- Firebase Auth enabled: Email/Password and Anonymous guest.
- Cloud Firestore database active in `asia-south1`.
- App login, signup, guest login, forgot password, profile setup, logout and delete account are connected to Firebase.
- Firestore profile document: `users/{uid}`.
- Phase 1 and Phase 2 Firestore rules are in `firestore.rules`: signed-in users can read public profiles/rooms/moments/family/community data, edit only their own profile, follow/unfollow, join rooms, sync seats/presence, send room/private chat, create moments/likes/comments, receive notifications, join family/communities, block/report and send support messages. Money/earnings fields are not client-writable and unspecified collections are denied.

## Start order

### Phase 1: Core social data — implemented in app, phone test pending

Build first, because every other feature depends on real users and rooms.

Collections:

- `users/{uid}`: nickname, gender, country, level, bio, avatar, familyId, host/agency status, createdAt, updatedAt.
- `users/{uid}/following/{targetUid}` and `users/{uid}/followers/{followerUid}`.
- `rooms/{roomId}`: title, hostUid, category, country, cover/theme, isVideo, isLocked, heat, onlineCount, createdAt, updatedAt.
- `rooms/{roomId}/members/{uid}`: role, seatIndex, muted, joinedAt.
- `rooms/{roomId}/messages/{messageId}`: senderUid, text, type, createdAt.

App work:

- Home room list reads live rooms from Firestore.
- Create room writes a real room document.
- Enter room joins member list; leave room removes/updates member.
- Room chat sends and receives real messages.
- Search reads users and rooms.
- Follow/unfollow writes real follow documents and updates counts safely.

Rules work:

- Public profile fields readable by signed-in users.
- Only owner can edit own profile.
- Only host/admins can edit room settings.
- Only room members can send room chat.
- Nobody can directly edit coins, beans, earnings, level rewards or rankings from the app.

### Phase 2: Social features — implemented in app, phone test pending

Collections:

- `moments/{momentId}` and `moments/{momentId}/comments/{commentId}`.
- `notifications/{uid}/items/{notificationId}`.
- `families/{familyId}`, `families/{familyId}/members/{uid}`.
- `communities/{communityId}`, `communities/{communityId}/members/{uid}`.
- `chats/{chatId}/messages/{messageId}` for private messages.
- `reports/{reportId}` and `blocks/{uid}/blocked/{targetUid}`.

App work:

- Moments feed, create, like/unlike, comments and share/copy link use Firestore; like/comment counts derive from subcollections.
- Private 1-to-1 chat uses deterministic `chats/{sortedUidA_sortedUidB}`, participant-only rules, last message, unread count and read timestamps.
- Notifications are created for follow, moment like/comment, private message, family join and clan summon. No push/FCM yet.
- Default Sweet Family is created idempotently by the first signed-in user who opens Family; that user becomes owner. Join/leave, members, daily check-in, once-per-day summon, owner announcement/background and `users/{uid}.familyId` are real.
- Five catalog communities are created idempotently on first join with exact catalog validation in rules; membership/counts and event reminders are real.
- Block/unblock, user/room reports and team support messages write real Firestore records. Reports/support are not readable by normal users except a sender can read own support messages.

### Phase 3: Real voice rooms — WebRTC mesh MVP implemented in app, phone test pending

Firebase does not provide live voice. To stay on Spark $0 with no paid RTC account and no secret keys in the app, Phase 3 MVP uses real WebRTC mesh audio with Firestore signaling:

- Package: `flutter_webrtc` with `permission_handler` for Android microphone permission.
- Signaling: `rooms/{roomId}/signals/{sortedUidA_sortedUidB}` for offer/answer and `candidates/{candidateId}` for ICE candidates. Lower UID is deterministic offerer to avoid glare.
- Only seated users capture/publish microphone audio. Listeners connect receive-only to seated publishers. Mute disables the real local audio track. Leaving seat/room/logout/dispose closes peer connections, stops local tracks, cancels signaling listeners and deletes pair signaling where feasible.
- Host mute/kick/seat-lock changes arrive through the existing room members stream and update local voice state.
- Room UI shows voice connecting/connected/muted/permission-denied/limit/error status and speaking ring from WebRTC audio-level stats where available.
- Mesh cap: maximum 8 seated publishers. A 9th seated publisher sees an honest voice-limit message instead of crashing.
- ICE uses public STUN only. There is no TURN server in the $0 MVP, so some NAT/mobile-network combinations may fail to connect even when signaling works.
- Mesh is for small rooms/testing. Professional scale still needs an SFU such as Agora, LiveKit or ZEGOCLOUD with Haroon-approved account/pricing and a token server. Do not put RTC secret keys inside the Flutter app.
- Updated `firestore.rules` must be published before phone testing. Parent agent publishes rules; Phase 3 code push does not publish them automatically.

Two-phone Phase 3 test after rules publish and `git pull`:

1. Phone A and Phone B log in with different accounts. A creates a room, B joins the same room.
2. A takes a seat and allows microphone permission. B stays listener. A speaks; B should hear A and room status should show Voice connected.
3. B takes a seat and allows microphone permission. Both speak one by one; both should hear each other and speaking ring should move.
4. A taps mute; B should stop hearing A and A status should show muted. A unmutes; B hears A again.
5. B leaves seat; A should still be heard by B as listener, B mic should stop publishing.
6. Host mutes or kicks B from seat; B voice should stop. B rejoins seat and voice should reconnect.
7. One phone denies microphone permission after clearing app permission; taking seat should show permission-denied error and return user off seat.
8. Leave room on one phone; other phone should no longer hear them. Rejoin and take seat again to check reconnect.
9. Test once on same Wi-Fi and once on mobile data. If mobile data fails while Wi-Fi works, record it as likely TURN/NAT limitation, not signaling success.

### Phase 4: Coins, gifts and earnings

Money-related values must be changed only by trusted server code, never directly by the app.

Needed:

- Firebase Cloud Functions or a small backend server.
- Blaze plan decision before Cloud Functions deployment, because Functions normally require billing enabled. Do not enable billing without Haroon's explicit approval.
- Wallet ledger collections: `wallets/{uid}`, `transactions/{transactionId}`, `giftTransactions/{transactionId}`.
- Gift sending checks balance on server, deducts coins, credits host beans/diamonds, updates rankings and writes ledger entries in one transaction.
- Host/agency commission calculated on server.
- Daily/weekly/monthly ranking jobs.
- Abuse controls: rate limits, duplicate request protection, audit logs.

### Phase 5: Payments, withdrawals, admin and moderation

Needed:

- Payment gateway decision: Google Play Billing for in-app coins, plus local methods only if legally and technically supported.
- Withdrawal requests, approval flow and payout records.
- Admin panel with server-side admin role checks.
- Moderation: reports queue, ban/mute users, close rooms, review agency/host applications.
- Push notifications with Firebase Cloud Messaging.
- Storage for avatars, room themes, clan backgrounds and moment media.
- Privacy policy, terms, account deletion and data export flows for Play Store.

### Phase 6: Playable games

Games stay as frontend shells until the main platform is complete. Haroon will send screen recordings game by game, and each game will be built from its recording.

Order:

1. Simple single-player / chance games first: 777, Dice, Mora, fruit wheel, slot-style games with server-side result and coin ledger.
2. Ludo next: board logic, dice, turns, room matching, reconnect, win rewards.
3. Fishing and heavier animated games last: original artwork, animation, sound, performance testing.
4. Every coin win/loss must be calculated or verified on trusted server code. The app must never decide its own coin reward.
5. Check Play Store gambling/real-money policy and Pakistan legal risk before launching coin games that can convert to earnings.

## Immediate next step

Phase 1, Phase 2 and Phase 3 WebRTC mesh app code are implemented. Haroon will test everything together after pulling latest code and after updated Firestore rules are published:

1. Account A creates a moment. Account B likes and comments. Account A checks the like/comment counts and notifications.
2. Account B follows Account A. Account A checks the follow notification.
3. Account A opens Account B from Search/profile and sends a private message. Account B checks chat list, unread count, opens chat, replies, and Account A checks the reply/unread clearing.
4. Account A opens Family first and joins Sweet Family, checks in, and changes announcement/background as owner. Account B opens Family, joins, checks member count/list, checks in, and sends clan summon. Account A checks the summon notification. Account B leaves and rejoins.
5. Both accounts join the same community, check real member count, save an event reminder, then one leaves and count decreases.
6. Account B blocks Account A from the real profile, checks Settings Block List, confirms private messaging is blocked, then unblocks. Report a user/room and send a Team Contacts support message; support message should appear under Your support messages with open status.
7. Report any exact phone/Firestore error for fixing before Phase 3.

Phase 1 limitations:

- Locked rooms are host-only for now; no plaintext password is stored and invite/password entry needs a trusted backend design.
- Presence is member-document based; if the app crashes, online status/count can stay stale until the user rejoins/leaves cleanly.
- Clear Chat only clears the local view; it does not delete other members' messages.

Phase 2 limitations:

- Moments are text-only; photo/video upload needs Storage in a later phase.
- Notifications are in-app only; push/FCM is Phase 5.
- Sweet Family is the only family for now; creating multiple families, ownership transfer, clan roles/permissions beyond owner/member, and family rooms are later work.
- Communities are a fixed five-community catalog; user-created communities and community posts/moderation are later work. Events are catalog events with real reminder records.
- Support messages are saved as open records; there is no support-agent reply inbox yet.
- Blocking prevents private messages and hides blocked users in Phase 2 lists, but full room/search/ranking exclusion and moderation enforcement need the admin/moderation phase.
- Gifts, coins, beans, rankings, games and store remain mock/local until later phases.

## Cost guardrails

- Keep Spark $0 for Auth/Firestore testing.
- Do not enable Blaze, billing, paid SMS, paid RTC or payment services without Haroon's explicit approval.
- Phone OTP remains off because SMS requires Blaze.
- Real coins/earnings must not launch until trusted server logic and ledger checks exist.
