# Ayome to Zomeo Frontend Audit

Date: 2026-12-10

## Method and limits

- No Ayome account was created and nobody logged into Ayome.
- No emulator was used. The VM has no Android SDK/adb/emulator for this task.
- Evidence used:
  - Haroon's recordings: `v1_125609.mp4`, `v2_125727.mp4`, `v3_125753.mp4`, `v4_130937.mp4`
  - Extracted frames and contact sheets: `sheet_v1.jpg`, `sheet_v234.jpg`
  - Splash/Host Center screenshots supplied by Haroon
  - Public Google Play listing and release notes for `com.ayome.sg`
  - Public web pages and public YouTube titles/descriptions found by search
- Ayome logo, photos, artwork and trademark assets were not copied. Zomeo keeps its own branding and original gradient/icon artwork.
- `Yes` below means the frontend screen/flow exists. It does not mean the feature has a real backend, real voice, real payment, or real multiplayer.
- Frontend completion comes before further backend migration, per Haroon's Dec 10 instruction.

## Public sources checked

- Google Play listing: https://play.google.com/store/apps/details?id=com.ayome.sg&hl=en_US
  - Latest public What's New found in search: Team contacts, room recommendations on the exit room page, improved clan module visuals on clan/profile pages.
  - Other public release-note snippets found: Community feature, Gold Bean coupons, game chest rewards, clan summon with custom clan page background upload, search/block/invite improvements, anchor/host center optimization, redesigned profile page, Room Seat Frame appearance.
- BitTopup Ayome page: https://bittopup.com/goods/ayome
  - Public description of voice rooms, animated gifts, PK battles, room customization, entrance effects, VIP, coins and numeric player ID recharge.
- MWM Ayome listing summary: https://mwm.ai:443/apps/ayome-more-than-voicechat/6446161440
  - Public summary mentions moments/content sharing, Memoji, daily/weekly/monthly Wealth and Charm rankings, gifts and group voice rooms.
- AppsXray Ayome page: https://appsxray.com/app/com.ayome.sg
  - Public release-history snippets mention Community, Gold Bean coupons, Team contacts, exit-room recommendations and clan visuals.
- Public YouTube search results:
  - `Ayome Voice Chat App Salary Update 2025 | Ayome App se paise kaise kamaye` — https://www.youtube.com/watch?v=BwbEZBjrwZU
    - Description/keywords point to salary, earning, agency joining and agency targets.
  - `Ayome Unlimite Gold Coins | How to get Free Ayome app gold coins` — https://www.youtube.com/watch?v=w13Z8BNmr7U
    - Only used as evidence that coin buying/recharge is a user-facing topic. Free-coin/hack claims were ignored and not implemented.
  - `best earning application ayome please take every information` — https://www.youtube.com/shorts/JbVg6MjFxLw
    - Title only; no reliable feature detail was taken from it.

## Gap list

| Ayome feature | Zomeo status after this pass | Evidence source | Priority |
|---|---|---|---|
| Splash / app entry | Yes | Haroon screenshots; v1-v4 app entry context | Done |
| Email/password login, guest login, forgot password | Yes, Firebase-backed | Zomeo current build; Ayome login flow not visible in supplied videos | Done |
| Phone OTP login | Missing | Ayome account/login screens not in supplied videos; public sources do not verify current flow | Medium, backend/billing decision |
| Home tabs: My / Popular / New / Video | Yes | v3, v4 home frames | Done |
| Home promo banners: recharge bonus / custom gift | Yes | v3, v4 home frames | Done |
| Home ranking cards: Lucky Gift / Charm / Game / CP / Family | Yes; cards now open matching ranking tabs where applicable | v3, v4 home frames | Done |
| Country chips and hot rooms | Yes | v3, v4 home frames | Done |
| Room list with host, room ID, heat/online, host line, video badge | Yes | v3, v4 home frames | Done |
| Search rooms/people | Yes | v3/v4 search icon; public release notes mention search improvements | Done |
| Create room with category, lock/password, background | Yes, local frontend | Public Ayome descriptions; Zomeo room flow | Done |
| Voice room seats / mic positions | Yes, local frontend; real voice missing | v3, v4 room frames | High for backend/RTC |
| Take seat, mute/unmute, leave mic | Yes, local frontend | v4 room/tools frames | Done frontend |
| Lock seat, kick/remove from mic, room admins | Yes, local frontend | v4 room/tools frames; v1 settings Admin of room | Done frontend |
| Room chat, system welcome, entrance message | Yes, local/mock chat | v3, v4 room frames | Done frontend |
| Room announcement | Yes, local frontend | v4 room frames | Done frontend |
| Room background/theme | Yes, local frontend | v1 Upload room theme; v4 room frames | Done frontend |
| Upload room theme screen | Yes, local frontend | v1 profile menu | Done frontend |
| Room share link copy | Yes | v4 tools Share Video | Done |
| Room inbox / Message sheet | Yes | v4 Message sheet | Done frontend |
| Room tools: Lucky Bag, 777, Dice, Mora | Yes, local frontend | v4 Tools sheet | Done frontend |
| Room tools: Gift record, How data, Share, Clear Chat, Mute, Gift effect, Entry effect | Yes, local frontend | v4 Tools sheet | Done frontend |
| Animated gifts / gift sheet | Partial: gift categories, quantity, target, coin deduction, chat/fly text; no real 3D gift animation assets | v4 room frames; BitTopup public page | High |
| Gift contributor ranking in room | Yes, added Top contributors sheet; local session scores update when user sends gifts | Public gift/ranking descriptions; v4 WIN/gift banners | Done frontend |
| WIN banner / big gift announcement | Yes, mock rotating banner | v4 room frames | Done frontend |
| Entrance banner/effect | Partial: local entrance banner and toggle; no vehicle/car entrance animation | v3/v4 room frames; BitTopup public page | Medium |
| PK battle | Partial: PK sheet/challenge UI exists; no live timed battle, opponent sync, score bar, or winner flow | BitTopup public page; Ayome-style room expectation | High |
| Exit room page with room recommendations | Yes, added ExitRoomScreen with rejoin, back home and recommended rooms | Google Play What's New | Done frontend |
| Minimised room return bar | Yes | Zomeo app shell; live-room UX pattern | Done frontend |
| Messages / chats | Yes, local/mock threads | v4 Message sheet | Done frontend |
| Notifications / official announcements | Yes | v4 Message sheet official team row | Done frontend |
| Team contacts | Yes, added searchable Support/Host/Agency/Safety/Payments contacts; messages saved locally only until support backend exists | Google Play What's New | Done frontend |
| Friend requests | Yes, local frontend | Messages flow; public invite/search/block notes | Done frontend |
| Block/report user and room | Yes, local frontend | Public safety descriptions; v1 settings Block List | Done frontend |
| Profile header: avatar, ID copy, level/SVIP pills, family badge | Yes | v1 profile frames | Done |
| Profile stats: Follow / Fans / Friends / Visitors | Yes | v1 profile frames | Done |
| Balance and SVIP cards | Yes | v1 profile frames | Done |
| Edit profile | Partial: nickname/bio local edit; avatar upload and Firestore profile sync for edits still pending | v1 profile; public profile redesign note | Medium |
| User profile: follow, message, gift, report, block | Yes, local frontend | Social/profile flow from videos/public descriptions | Done frontend |
| CP / relation invite and profile visual | Yes, added clan/CP card and local CP invite toggle on user profile | v1 Store Special CP cards; home CP ranking card | Done frontend |
| Host Center dashboard | Yes | v1 Host Center frames and screenshots | Done frontend |
| Host working data today/week, gold/diamond/spenders charts | Yes, mock data | v1 Host Center frames/screenshots | Done frontend |
| Host auto message for new users | Yes, local frontend | v1 Host Center frame | Done frontend |
| Join another agency / agency IDs | Partial: agency screen and apply flows exist; real agency membership/backend missing | v1 Host Center/profile; YouTube agency/salary titles | High backend |
| Agency application | Yes, local frontend form | v1 settings Apply to be agency | Done frontend |
| BD application | Yes, local frontend form | v1 settings Apply to be BD | Done frontend |
| Agency commission calculator | Yes, local frontend | Agency/host earning model; YouTube agency titles | Done frontend |
| Medal gallery | Yes | v1 profile menu | Done frontend |
| Store categories: Car, Frame, Seat Frame, Mic Wave, Special, Unique ID | Yes | v1 Store frames | Done frontend |
| Store Sell / Exhibits / Custom | Yes, local ownership/custom request | v1 Store frames | Done frontend |
| My Dress / owned cosmetics | Partial: dress tabs exist; equipping cosmetics does not yet change room/profile visuals everywhere | v1 profile menu; public Room Seat Frame note | Medium |
| Room Seat Frame appearance | Partial: store/dress items exist; seat frame not visibly applied to room seats | Public release-note snippet; v1 Store | Medium |
| Family ranking | Yes | v1 Family Ranking frame | Done frontend |
| Family/clan home page | Yes, added FamilyScreen with clan banner, stats, goal, members, announcement | Google Play clan visuals note; v1 Family menu/ranking | Done frontend |
| Clan profile visuals | Yes, improved profile clan badge/card and user-profile clan card | Google Play What's New | Done frontend |
| Clan summon | Yes, local frontend once-per-session summon state; push delivery needs backend | Public release-note snippet | Done frontend |
| Custom clan page background | Partial: built-in gradient background picker added; real image upload/storage missing | Public release-note snippet | Medium |
| Family check-in / join / leave | Yes, local frontend | Clan/family module expectation | Done frontend |
| Level screen and badges | Yes | v1 profile Level row | Done frontend |
| VIP/SVIP screen | Yes, local frontend | v1 SVIP card; BitTopup VIP description | Done frontend |
| Rankings: Wealth / Charm | Yes, added Wealth and Charm tabs | MWM public summary; home Charm card | Done frontend |
| Rankings: Daily / Weekly / Monthly | Yes, added Monthly period | MWM public summary | Done frontend |
| Rankings: CP | Yes, added CP pair ranking tab | Home CP card; v1 Store CP items | Done frontend |
| Rankings: Hosts / Rooms / Family | Yes | Home ranking cards; v1 family ranking | Done frontend |
| Moments feed, create, like, comment, share | Yes, local/mock | Public moments/content descriptions | Done frontend |
| Community feature | Yes, added CommunityScreen with categories, join/leave, events/reminders, Moments and clan links | AppsXray public release snippet | Done frontend |
| Memoji / avatar creation | Missing | MWM public summary | Low |
| Tasks, daily check-in, missions, invite code | Yes, local frontend | Tasks/rewards flow; public invite improvements | Done frontend |
| Wallet coins/beans, recharge packs, payment methods | Partial: frontend/mock payment only; no real payment gateway | v1 Balance; BitTopup/YouTube coin topics | High backend |
| Gold Bean coupons | Yes, added claimable local coupons in Wallet | AppsXray public release snippet | Done frontend |
| Withdraw / payout records | Partial: frontend/mock only; no real payout backend | Host/agency earning model; YouTube salary titles | High backend |
| Transactions and gift records | Yes, local frontend | Wallet/host flow | Done frontend |
| Game Center grid | Yes, shell grid | v2 Game Center frames | Done frontend shell |
| Game Room / Ludo rooms / Join | Yes, local shell | v2 Game Room frames | Done frontend shell |
| Playable games | Missing by prior Haroon exclusion; games remain shells | v2 games; Haroon instruction | Deferred |
| Game chest rewards | Yes, added one-time local Game chest claim for Win Golds | Public release-note snippet | Done frontend |
| Win Golds milestones | Yes | v2 Game Center header | Done frontend |
| Settings: language, privacy, media/playback, room admins, block list, cache, about, logout/delete | Yes | v1 Settings frame | Done frontend |
| Feedback & Help | Yes | v1 profile menu | Done frontend |
| Full Urdu localization | Partial: language selector exists; full UI translation missing | Ayome public languages include English/Turkish/Arabic in one listing summary; Zomeo user need | Medium |
| Real voice/RTC | Missing | Core Ayome feature from all room videos/public pages | Critical backend |
| Real rooms/chat/gifts/coins sync | Missing; mock/local only | Core platform requirement | Critical backend |
| Real payments, withdrawals, host salary | Missing | Host/agency/coin evidence | Critical backend |
| Admin/moderation panel | Missing | Platform safety/operations requirement | High backend |
| Push notifications | Missing | Clan summon/team contacts/events need delivery backend | Medium backend |

## Implemented in this pass

1. Family/Clan home screen:
   - Clan banner visuals, level/rank, members/points/online stats, weekly goal progress.
   - Daily clan check-in, clan summon, family room entry, join/leave.
   - Built-in clan background picker.
   - Clan announcement and top members with profile links.
2. Team contacts:
   - Search and category filters for Support, Host, Agency, Safety and Payments.
   - Online/offline and hours display.
   - Local saved-message flow with honest wording that support inbox backend is pending.
   - Linked from Messages header and Messages list.
3. Exit room recommendations:
   - Leaving a room now opens an exit page instead of only returning home.
   - Shows exited room, rejoin action, back-to-home action and recommended rooms.
   - Recommendation scoring uses category match, followed hosts, heat/online/coins and video rooms.
4. Rankings upgrade:
   - Wealth, Charm, CP, Hosts and Rooms tabs.
   - Daily, Weekly and Monthly periods.
   - Home Charm/CP/Lucky Gift/Game cards open the matching ranking tab.
5. Room Top contributors:
   - Added Top button in room header.
   - Contributor sheet lists local session gift points.
   - Sending a gift adds the current user to contributor scores.
6. User profile clan/CP visuals:
   - Clan card with View clan action.
   - Local CP invite toggle.
7. Game chest:
   - Added one-time local game chest claim in Game Center header.
   - Awards 100 Win Golds once.
8. Community:
   - Added Community screen with category filters, join/leave communities, event reminders, Moments link and clan link.
   - Linked from Me menu and Moments app bar.
9. Gold Bean coupons:
   - Added claimable local coupons in Wallet.
   - Claiming adds beans once and records a transaction.
10. Tests:
    - Added small-phone rendering coverage for Family, Team Contacts, Exit Room and Community.
    - Added flow tests for clan check-in/summon/background, team contact search/message, exit recommendations, rankings tabs/period, game chest, community join and coupon claim.

## Still needs Haroon's own Ayome recording or screenshots to verify

These were not visible clearly enough in the supplied videos or public sources:

- Exact current Ayome login/signup screens and available login methods.
- Exact Team contacts layout, contact names, categories and chat behavior.
- Exact exit-room recommendation layout and ranking logic.
- Exact clan home/profile layout, clan roles, permissions, summon flow and background upload flow.
- Exact Community tab placement, community creation flow, moderation and event flow.
- Exact PK battle start flow, timer, score bar, punishment/winner states and gift contribution rules.
- Exact gift panel categories, gift names/prices, combo sending, lucky gift return rules and full-screen gift animations.
- Exact room seat layouts for different room types, seat frame visuals, mic wave visuals and entrance car animations.
- Exact host salary/agency/BD dashboards, targets, commission tables and withdrawal rules.
- Exact wallet coupon rules, expiry, recharge bonus rules and payment methods by country.
- Exact game chest reward rules and whether Win Golds convert to coins/beans.
- Exact Moments creation media flow, Memoji/avatar creation and profile decoration equip flow.
- Exact notifications, push prompts, privacy controls and account safety flows.

## Honest remaining gaps

- Frontend is much closer to the Ayome feature set, but it is not a pixel-perfect copy and should not be claimed as identical.
- Most social/economy data is still mock/local. Real backend migration remains after frontend, as instructed.
- Real voice rooms need an RTC provider/service; Firebase alone does not provide live voice.
- Coins, beans, gifts, host earnings, agency commission, coupons and withdrawals need trusted backend logic before real money use.
- Playable games remain shells by prior instruction.
- Full Urdu localization, avatar/Memoji creation, real image uploads, push notifications and admin/moderation remain pending.
