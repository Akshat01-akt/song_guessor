# Songzy Plans & Payments — Design

**Date:** 2026-09-26 · **Status:** awaiting review
**Scope:** sub-project 1 of 3 (1: plans & payments → 2: custom quiz builder → 3: multiplayer)
**Platforms:** Android app (Flutter) and website (Next.js), shared FastAPI backend. iOS / App Store is out of scope for now.

## 1. Goal

Free users can play 3 quizzes a day; two paid monthly/yearly subscriptions (Songzy Plus, Songzy Pro)
unlock everything else. A plan bought on either platform unlocks both, because the backend keeps the
single record of what each user is entitled to. Custom quiz and multiplayer are gated by plan when those
sub-projects ship.

**Success criteria**
- A free user's 4th non-daily quiz of the day is refused by the server and shows the limit screen.
- A Plus/Pro purchase on Android (Google Play) or the website (Razorpay) unlocks the tier on both within seconds.
- Renewals, cancellations, failed payments and expiry update the tier with no user action.
- Everything is testable end-to-end in test mode (Play license testers, Razorpay test keys) with no real money.

## 2. Plans

| | 🆓 Free | ⭐ Songzy Plus | 👑 Songzy Pro |
|---|---|---|---|
| **India** | ₹0 | ₹99/mo · ₹799/yr | ₹199/mo · ₹1,499/yr |
| **Rest of world** | $0 | $2.99/mo · $19.99/yr | $5.99/mo · $39.99/yr |
| Quizzes per day | 3 (Daily Challenge free, not counted) | Unlimited | Unlimited |
| Game modes | Classic, Speed, Streak | All 7 | All 7 |
| Difficulty | Easy, Medium | All | All |
| Song sources | Quick Play (random), Genre, Artist | + Playlist import | + Playlist import |
| Quiz packs | Packs marked `free` | `free` + `plus` | All (incl. `pro`) |
| Daily archive (replay past days, unranked) | – | ✓ | ✓ |
| Statistics | Basic (today's profile) | Detailed | Advanced |
| Badge | – | ⭐ | 👑 |
| Themes | Light / Dark | + Plus themes | All themes |
| Animated profile card effect | – | – | ✓ |
| Custom quiz *(sub-project 2)* | – | ✓ | ✓ Advanced |
| Multiplayer *(sub-project 3)* | Quick match, limited | Unlimited + private rooms | + host tournaments |

- **Detailed stats:** favourite genres and artists, average response time, best score per mode.
- **Advanced stats:** adds score trend over time and per-song history. All come from data the backend already records (`quiz_answers.response_time_ms`, song genre/artist).
- Later, gated when built and not in this sub-project: hints/skips (2·1 / 10·5 / unlimited per day), AI quiz generator (– / limited / ✓), early access (Pro), ads, XP/levels, consumables, season pass, family sharing.

## 3. Backend

### 3.1 Plan definitions — `app/core/plans.py`
Plain Python constants, one `PlanRules` per tier (`free`, `plus`, `pro`): `daily_quiz_limit` (int | None),
`game_modes`, `difficulties`, `sources`, `pack_tiers`, `daily_archive`, `stats_level` (`basic`/`detailed`/`advanced`),
`badge`, `themes`, `animated_profile`. A helper `tier_at_least(user_tier, required)` orders free < plus < pro.
Prices and provider product IDs live in the same module, keyed by region (`IN`, `INTL`) and period (`monthly`, `yearly`).

### 3.2 Data model (one Alembic migration)
- `quiz_packs.required_tier` — enum `free|plus|pro`, default `plus`; seed two existing packs as `free`.
- `subscriptions`
  - Columns: `id`, `user_id` (FK), `tier` (`plus|pro`), `period` (`monthly|yearly`), `provider` (`google_play|razorpay`), `provider_subscription_id` (unique: Play purchase token / Razorpay subscription id), `product_id`, `region` (`IN|INTL`), `status` (`pending|active|in_grace|on_hold|canceled|expired`), `current_period_end`, `auto_renew`, `created_at`, `updated_at`.
  - Index on (`user_id`, `status`).
- `payment_events` — `id`, `provider`, `event_id` (unique per provider), `type`, `payload` JSONB, `received_at`. Makes webhook/notification processing idempotent.

### 3.3 Entitlement — `app/services/entitlement_service.py`
- `current_tier(user)`: the highest tier among subscriptions with `status in (active, in_grace)`, or `status == canceled` and `current_period_end > now`; otherwise `free`.
- `free_quizzes_used_today(user)`: count of `quiz_sessions` started since today's 00:00 UTC whose quiz `source_type != daily`. Same reset moment as the Daily Challenge; no new table.

### 3.4 Enforcement (server-side, never trusts the client)
- `POST /quizzes`: a game mode, difficulty, source or pack above the user's tier returns `403 {"detail": {"code": "plan_required", "required_tier": "plus"|"pro", "message": …}}`.
- `POST /quizzes/{id}/sessions`: for a free user at the limit (non-daily quiz), returns `403 {"detail": {"code": "daily_limit_reached", "limit": 3, "resets_at": …}}`.
- `GET /quiz-packs` gains `required_tier` and `locked` per pack.
- Sessions already started are never interrupted by an expiry.
- The existing 409 on the Daily Challenge's second attempt is unchanged.

### 3.5 Region
Decided on the server per request:
1. the hosting edge's country header (`CF-IPCountry`, else `X-Vercel-IP-Country`);
2. otherwise `settings.default_price_region`, which is `IN` locally.

`IN` → INR prices/plans; anything else → `INTL` (USD). The client never chooses the region. On Android, Google Play prices by country itself, so the region only matters on the website.

### 3.6 Endpoints
| Method | Path | Purpose |
|---|---|---|
| GET | `/plans` | Catalogue for the caller's region: tiers, features, prices, Play product IDs, Razorpay plan IDs |
| GET | `/users/me/entitlement` | `tier`, `provider`, `period`, `status`, `current_period_end`, `auto_renew`, `free_quizzes_used`, `free_quizzes_limit`, `resets_at`, `features` |
| POST | `/billing/google/verify` | `{product_id, purchase_token}` → verify with Play Developer API, link to user, acknowledge, return entitlement |
| POST | `/billing/google/rtdn` | Pub/Sub push endpoint for Real-time Developer Notifications |
| POST | `/billing/razorpay/subscriptions` | `{tier, period}` → create Razorpay subscription (region from §3.5) → `{subscription_id, key_id}` |
| POST | `/billing/razorpay/verify` | `{razorpay_payment_id, razorpay_subscription_id, razorpay_signature}` → verify HMAC, activate |
| POST | `/billing/razorpay/webhook` | Razorpay webhooks (HMAC-verified) |
| POST | `/billing/razorpay/change` | `{tier}` → upgrade/downgrade the web subscription |
| POST | `/billing/razorpay/cancel` | Cancel at end of the paid period |

`LeaderboardEntry` and `/users/me` gain `plan` (`free|plus|pro`) for badges. All billing endpoints are
authenticated (except the two webhooks, which are signature-verified) and rate-limited.

### 3.7 Google Play flow
- **Products:** subscriptions `songzy_plus` and `songzy_pro`, each with base plans `monthly` and `yearly`. Prices are set per country in Play Console (India ₹99/₹799, ₹199/₹1,499; USD equivalents of §2 elsewhere).
- **Verify:**
  1. The app buys with `obfuscatedAccountId` = SHA-256 of the Songzy user id.
  2. The backend calls `purchases.subscriptionsv2.get` with a service account and requires the account id to match and the state to be active or in grace.
  3. It upserts the `subscriptions` row and acknowledges the purchase.
  - A token already linked to another user returns `409 {"code": "subscription_other_account"}`.
- **RTDN:** a Pub/Sub push subscription posts to `/billing/google/rtdn`.
  1. The endpoint verifies the push request's Google-signed OIDC token.
  2. It dedupes on `messageId` via `payment_events`.
  3. It re-fetches `subscriptionsv2` as the source of truth, then updates status and `current_period_end`.
- **Plan changes:** Plus→Pro uses `ChangeSubscriptionParam` with immediate proration (charge prorated price). Pro→Plus uses deferred replacement (takes effect at renewal).
- **Restore:** on app start after login, the app re-sends past purchases to `/billing/google/verify`.

### 3.8 Razorpay flow (website)
- **Plans:** eight plans: {plus, pro} × {monthly, yearly} × {INR, USD}. Their ids go in settings, and **international payments must be enabled** on the account.
  - Setup must confirm that USD subscriptions are available. If not, `INTL` web checkout falls back to Stripe, which is a follow-up and not built in this sub-project.
- **Create:** the backend creates the subscription with `notes.user_id` and a `pending` row. The website opens Razorpay Checkout (`checkout.razorpay.com/v1/checkout.js`) with the returned `subscription_id`.
- **Verify:** the backend checks `HMAC_SHA256(payment_id + "|" + subscription_id, key_secret)` and fetches the subscription for `current_end`. The row becomes `active`.
- **Webhooks:**
  - Verify `X-Razorpay-Signature` with the webhook secret and dedupe on `x-razorpay-event-id`.
  - Handle: `subscription.activated` (activates even if the browser never called verify), `subscription.charged` (renewal → extend `current_period_end`), `subscription.pending` (→ `in_grace`), `subscription.halted` (→ `on_hold`), `subscription.cancelled`, `subscription.completed`.
- **Change/cancel:** use Razorpay's subscription update (new `plan_id`, effective now for upgrades, at cycle end for downgrades) and cancel with `cancel_at_cycle_end=1`.

### 3.9 One subscription per user
- A user with an active subscription on one provider can't start one on the other: `409 {"code": "subscription_elsewhere", "provider": …}`.
- The clients show "managed on Google Play / the website" instead of buy buttons.
- Upgrades happen on the provider where the user subscribed.

### 3.10 Settings (env)
- **Google:** `GOOGLE_PLAY_PACKAGE_NAME`, `GOOGLE_SERVICE_ACCOUNT_FILE`, `GOOGLE_RTDN_AUDIENCE`.
- **Razorpay:** `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, plus the 8 `RAZORPAY_PLAN_*` ids.
- **General:** `DEFAULT_PRICE_REGION`, `BILLING_ENABLED`.
  - `BILLING_ENABLED=false` means every user is treated as Pro, so local development of other features isn't blocked. It defaults to `true` in production.

New dependencies:
- **Backend:** `google-api-python-client`, `google-auth`, `razorpay`.
- **App:** `in_app_purchase` and `in_app_purchase_android`.
- **Website:** none; Razorpay Checkout is loaded as a script.

## 4. Screens (Android app and website, same behaviour)

1. **Plans screen** (`/plans` route on both)
   - Layout: a Monthly/Yearly toggle (yearly shows the saving: Plus 33%, Pro 37% in INR) and cards Free / ⭐ Plus ("Most popular") / 👑 Pro, each with the ✓/✗ list from §2, the price and a buy button.
   - Current plan and managed-elsewhere states.
   - Required text and actions: auto-renew notice, terms and privacy links, and on Android **Restore purchases**.
   - Prices: Android shows Google's localized prices; the website shows `/plans` for its region.
   - Uses the existing animated backdrop.
2. **Locks:** game modes, Hard/Mixed, playlist import and paid packs show 🔒 with a Plus/Pro chip. Tapping one opens the plans screen with that tier pre-selected.
3. **Free counter and limit screen:** Home shows "2 of 3 free quizzes left today". A `daily_limit_reached` response shows "You've completed today's free games!" with a countdown to `resets_at`, **Unlock unlimited**, and **Play the Daily Challenge** when it's still available.
4. **Purchase states:** "Confirming your purchase…" overlay → success (badge animates in, confetti) → entitlement refresh, no restart. User cancel closes quietly; a failure shows a short message.
5. **Your plan** card on Profile: tier, provider, renew/end date, Upgrade / Manage.
   - Android Manage opens Google Play's subscription page.
   - The website shows Cancel ("Pro until 26 Oct").
   - A "Payment failed — update your payment method" banner appears while `in_grace` / `on_hold`.
6. **Perks:**
   - ⭐/👑 badge beside the username on Profile and in leaderboard rows.
   - Plus/Pro themes in Appearance.
   - Pro animated profile card effect.
   - Daily archive screen and detailed/advanced stats screens.

## 5. Edge cases

- **Google purchase confirmed by Google but backend unreachable:** the app doesn't complete the purchase, retries with backoff and on next launch, and shows "We'll finish confirming shortly". It must succeed inside Google's 3-day acknowledgement window.
- **Browser closed after Razorpay payment:** `subscription.activated` webhook activates the plan.
- **Failed renewal:**
  - Google: grace period, then account hold.
  - Razorpay: `pending` → `halted`.
  - Access continues during grace, then drops to Free.
- **Existing users:** everyone starts Free. History, scores and leaderboards are unaffected.
- **Time:** only server time (UTC) is used for limits and expiry.

## 6. Testing

- **Backend (new `pytest` setup, `backend/tests/`):**
  - Plan rules, `current_tier` over mixed subscription states, and the free count excluding daily quizzes.
  - The two 403 codes, region resolution, Razorpay signature verification (known vectors), webhook idempotency, Google verify/RTDN against a mocked Play API client, and the one-subscription rule.
- **Website (vitest):** price/saving formatting, lock-state mapping from `features`, error-code → screen mapping. A manual end-to-end checkout in Razorpay test mode.
- **App (flutter test):** plans screen states, lock chips, limit dialog, and the billing service against a fake `InAppPurchase` platform. A manual test purchase with a Play license tester.
- **Docs:** `API_REFERENCE.md` (endpoints, error codes), `MOBILE_STATUS.md` / `WEBSITE_STATUS.md`, `GAMEPLAY_MECHANICS.md` (free limits), and new `docs/PAYMENTS_SETUP.md` (Play Console products and license testers, Google Cloud service account and Pub/Sub, Razorpay plans/webhook/international payments, local tunnel for webhooks).

## 7. Risks and open items

- **Music rights:** quizzes play iTunes 30-second previews. Charging for access to them may conflict with Apple's preview terms. This needs a licensing check before the paywall goes live (it doesn't block building).
- **Razorpay USD subscriptions** depend on account approval (§3.8 fallback).
- **Google Play testing** needs a Play Console account and the app on a testing track before real test purchases work.
- **VPN users** may see Indian web prices; accepted.
