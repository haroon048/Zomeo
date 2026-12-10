# Zomeo Backend Plan

Date: 2026-12-10

## Already done

- Firebase project: `zomeo-523c2` on Spark plan, $0, no billing.
- Android app registered: `com.zomeo.app`.
- Firebase Auth enabled: Email/Password and Anonymous guest.
- Cloud Firestore database active in `asia-south1`.
- App login, signup, guest login, forgot password, profile setup, logout and delete account are connected to Firebase.
- Firestore profile document: `users/{uid}`.
- Phase 1 Firestore rules are in `firestore.rules`: signed-in users can read public profiles/rooms, edit only their own profile, follow/unfollow, join rooms, sync seats/presence, and send room chat as online members. Money/earnings fields are not client-writable and unspecified collections are denied. Rules must be published in Firebase Console before phone testing if the console still has the old owner-only rules.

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

### Phase 2: Social features

Collections:

- `moments/{momentId}` and `moments/{momentId}/comments/{commentId}`.
- `notifications/{uid}/items/{notificationId}`.
- `families/{familyId}`, `families/{familyId}/members/{uid}`.
- `communities/{communityId}`, `communities/{communityId}/members/{uid}`.
- `chats/{chatId}/messages/{messageId}` for private messages.
- `reports/{reportId}` and `blocks/{uid}/blocked/{targetUid}`.

App work:

- Moments feed, create, like, comment and share use Firestore.
- Private chat and notifications become real.
- Family/clan join, check-in, summon request and members become real.
- Community join/leave and events become real.
- Block/report write real records for moderation.

### Phase 3: Real voice rooms

Firebase does not provide live voice. Add an RTC provider such as Agora, LiveKit or ZEGOCLOUD after comparing free quota, Pakistan availability, Flutter SDK quality and price.

Needed:

- RTC account/project.
- Token server or Firebase Cloud Function to generate room tokens.
- Android microphone permission.
- Seat/mic state synced through Firestore or RTC data channel.
- Host controls: mute, remove from seat, lock seat, room admins.
- Background/foreground and reconnect handling.

Do not put RTC secret keys inside the Flutter app.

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

Phase 1 app code is implemented. Before moving to Phase 2:

1. Publish the Phase 1 `firestore.rules` in Firebase Console project `zomeo-523c2` if not already published.
2. Haroon pulls latest code and runs the app.
3. Test with two accounts: create room, second account sees it on Home, joins, both chat, seat/mute sync, search and follow/unfollow, leave room.
4. Fix any phone/Firestore rule errors found in that test.

Phase 1 limitations:

- Locked rooms are host-only for now; no plaintext password is stored and invite/password entry needs a trusted backend design.
- Presence is member-document based; if the app crashes, online status/count can stay stale until the user rejoins/leaves cleanly.
- Clear Chat only clears the local view; it does not delete other members' messages.
- Gifts, coins, beans, rankings, moments, private chat, family/community data, games and store remain mock/local until later phases.

## Cost guardrails

- Keep Spark $0 for Auth/Firestore testing.
- Do not enable Blaze, billing, paid SMS, paid RTC or payment services without Haroon's explicit approval.
- Phone OTP remains off because SMS requires Blaze.
- Real coins/earnings must not launch until trusted server logic and ledger checks exist.
