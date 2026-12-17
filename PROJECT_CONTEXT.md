<!-- File: PROJECT_CONTEXT.md -->

# KhetConnect: Project Context

> Paste this whole file at the start of every new chatbot prompt.

## What it is

Community-based farm equipment and labor sharing platform for smallholder farmers in India.
Providers list equipment/labor with a daily rate and availability dates; farmers search nearby,
request a booking, provider accepts, they connect by phone, then rate each other.

## Tech Stack

- Backend: Python 3.11+ / FastAPI, SQLAlchemy 2.0 (sync) + psycopg2, GeoAlchemy2 + Shapely, Pydantic v2 (+ pydantic-settings), PyJWT
- Frontend: Flutter 3.41 / Dart 3.11 (mobile-first, Android only for now). Package name `khetconnect` (imports: `package:khetconnect/...`), Android applicationId `in.khetconnect.khetconnect`. **State management: Riverpod 3 (`flutter_riverpod ^3.3.2`, `Notifier` classes, folder `lib/providers/`), used consistently for the rest of the build.** HTTP: `dio ^5.11`. Navigation: `go_router ^17.5`. Secure token storage: `flutter_secure_storage ^11.2`. Device settings (language): `shared_preferences`. Localisation: `flutter_localizations` + `intl` with gen-l10n (English `en`, Hindi `hi`, Telugu `te`).
- DB: PostgreSQL 16 + PostGIS 3.4 (Docker image `postgis/postgis:16-3.4` for local dev)
- Auth: Phone OTP (SMS) -> JWT access token (30 days), no passwords/email
- API: REST, prefix `/api/v1`, documented in `API_CONTRACT.md` (currently v0.4); Swagger at `/docs`
- Tests: pytest + httpx (run from `backend/`: `python -m pytest -v`; DB tests auto-skip if Postgres is down)

## Local dev setup (Windows / PowerShell)

- Start the DB from the project root: `docker compose up -d db`. The app reaches it on the port in `backend/.env` (`DATABASE_URL`, currently port 5433); it must match the port published in `docker-compose.yml`.
- Activate the venv from `backend/`: `.\.venv\Scripts\Activate.ps1`.
- Run the server from `backend/` as `python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8001`. Port 8000 is blocked on this machine (WinError 10013), so the dev server uses **8001**. `--reload` does not re-read `.env`; restart after editing it. For a physical phone on Wi-Fi use `--host 0.0.0.0` and allow the port in Windows Firewall.
- The OTP code is printed in the uvicorn terminal (`SMS_PROVIDER=console`).
- PowerShell is not bash: `curl` is an alias for `Invoke-WebRequest`, and `VAR=value` does not work. Use `Invoke-RestMethod` (a helper `Api METHOD "/path" $token @{body}` was used for manual tests), Postman, or Swagger at `http://localhost:8001/docs`.
- A psql shell into the dev DB: `docker exec -it khetconnect-db psql -U khet_user -d khetconnect`.
- Flutter (from `frontend/`): `flutter pub get` (also generates the l10n classes into `lib/l10n/generated/`), `flutter emulators` / `flutter emulators --launch <id>`, `flutter run`, `flutter analyze`. Test target is the Android emulator; it reaches the PC at `http://10.0.2.2:8001`.
- `flutter doctor` shows `[!] Android license status unknown`. This is cosmetic (the new Android command-line tools deprecate `sdkmanager`); `licenses/android-sdk-license` exists and builds work.
- The backend base URL lives in ONE file, `frontend/lib/config/app_config.dart` (emulator / phone-on-LAN / production), or override with `flutter run --dart-define=API_BASE_URL=...`.
- Physical phone (faster than the emulator): enable USB debugging, run `adb reverse tcp:8001 tcp:8001` after each reconnect, then `flutter run -d <device-id> --dart-define=API_BASE_URL=http://localhost:8001/api/v1`.
- `.arb` files must be pure JSON: no `// File:` comment line at the top.

## Working agreement with the chatbot

- I paste files manually. Always output COMPLETE files (never diffs or "...rest unchanged"), each in its own code block with `# File: <full path>` as the first line.
- Only modify files listed under "Files Created So Far". If a new file is needed, say so and give its full path.
- Start each response with a "Files to modify" section (existing files) separate from "New files".
- Do not change the schema or API contract silently. If a change is needed, show the updated `001_init.sql`-style migration (`002_...sql`) and the updated `API_CONTRACT.md` section.
- Ask me to paste any existing file whose contents the chatbot has not seen, instead of guessing names and imports.
- Give the exact commands and dependency changes FIRST, before any Dart code, when a stage adds packages.

## Folder Structure

```text
khetconnect/
├── .gitignore
├── docker-compose.yml
├── PROJECT_CONTEXT.md
├── API_CONTRACT.md
├── backend/
│   ├── .env.example
│   ├── requirements.txt
│   ├── pytest.ini
│   ├── migrations/001_init.sql
│   ├── tests/test_auth.py  test_resources.py  test_bookings.py
│   └── app/
│       ├── main.py  config.py  db.py  deps.py
│       ├── core/errors.py
│       ├── models/      user, resource, availability_slot, booking, rating, otp_code
│       ├── schemas/     enums, common, auth, user, resource, slot, booking, rating
│       ├── routers/     auth, users, resources, slots, bookings, ratings
│       └── services/    geo, sms, otp, auth, user, resource, booking, rating
└── frontend/            (Flutter app, package `khetconnect`, Android only)
    ├── pubspec.yaml
    ├── l10n.yaml
    ├── android/app/src/main/AndroidManifest.xml
    └── lib/
        ├── main.dart
        ├── config/      app_config.dart   (BASE URL: the file edited most often)
        ├── theme/       app_theme.dart
        ├── l10n/        app_en.arb  app_hi.arb  app_te.arb  l10n.dart  generated/ (by flutter pub get)
        ├── models/      app_user, auth_session, profile_draft
        ├── services/    api_client, api_exception, token_storage, auth_service
        ├── providers/   core_providers, auth_provider, locale_provider, profile_draft_provider
        ├── router/      app_router.dart
        ├── widgets/     big_button, step_scaffold, choice_card, language_options, error_banner
        └── screens/     splash, phone, otp, setup_language, setup_name, setup_role, setup_place, home
```

(This replaces the earlier planned `lib/core` + `lib/features` layout. New stages add screens under `lib/screens/`, services under `lib/services/`, providers under `lib/providers/`, models under `lib/models/`.)

## Database Schema (source of truth: `backend/migrations/001_init.sql`)

All PKs are UUID (`gen_random_uuid()`). Enums are VARCHAR + CHECK. Location is `GEOGRAPHY(Point,4326)` with GiST index.

| Table              | Columns                                                                                                                                                                                                                                          |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| users              | id, phone_number (unique, E.164), name?, role (farmer/provider/both, default farmer), village?, district?, location?, language_pref (default 'hi'), trust_score numeric(3,2) default 0, rating_count int default 0, created_at                   |
| resources          | id, owner_id->users, type (equipment/labor), subtype, description?, daily_rate numeric(10,2) >= 0, capacity_note?, location (not null), is_active (default true), created_at, updated_at                                                         |
| availability_slots | id, resource_id->resources (cascade), start_date, end_date (inclusive), is_booked. EXCLUDE constraint: no overlapping slots per resource                                                                                                         |
| bookings           | id, requester_id->users, resource_id->resources, slot_id->availability_slots, status (pending/accepted/rejected/completed/cancelled), requested_at, task_description?, updated_at. Partial unique index: one accepted/completed booking per slot |
| ratings            | id, booking_id->bookings, rated_by->users, rated_user->users, score 1-5, comment?, created_at. UNIQUE(booking_id, rated_by); rated_by <> rated_user                                                                                              |
| otp_codes          | id, phone_number, code_hash, expires_at, attempts, consumed, created_at (supporting table for OTP auth)                                                                                                                                          |

## API summary (details in `API_CONTRACT.md` v0.4)

- Implemented: `GET /health`; auth (`/auth/request-otp`, `/auth/verify-otp`); users (`GET /users/me`, `PATCH|PUT /users/me`, `GET /users/{id}`, `GET /users/{id}/ratings`); resources (`POST /resources`, `GET /resources/discover`, `GET /resources/mine`, `GET /resources/{id}`, `PATCH|PUT /resources/{id}`, `DELETE /resources/{id}`); availability (`POST|GET /resources/{id}/availability`, `DELETE /resources/{id}/availability/{slot_id}`); bookings (`POST /bookings`, `GET /bookings/incoming`, `GET /bookings/outgoing`, `GET /bookings/{id}`, `PATCH /bookings/{id}/respond` with `{"action":"accept"|"reject"}`, `PATCH /bookings/{id}/complete`, `PATCH /bookings/{id}/cancel`); ratings (`POST /bookings/{id}/rating`).
- Nothing is 501 any more (Stage 3 code delivered; see "Completed Stages" for the verification caveat).
- `GET /resources` (plain list) no longer exists; search is `GET /resources/discover`. Slot paths are `/availability`, not `/slots`. The old `GET /bookings?role=`, `POST /bookings/{id}/accept|reject` and `POST /bookings/{id}/ratings` routes were removed in v0.4.
- Used by the Flutter app so far (Stage 4): `POST /auth/request-otp`, `POST /auth/verify-otp`, `GET /users/me`, `PATCH /users/me`.

## Conventions

- API exposes `lat`/`lng`; DB stores one `location` geography column. WKT point order is `POINT(lng lat)`. Use `services/geo_service.py` everywhere: `make_point(lat, lng)` builds a value to STORE, `geog_point(lat, lng)` builds an SQL expression to COMPARE against in queries, `lat_lng(location)` reads a stored value back.
- Radius search uses `ST_DWithin(location, point, metres)` as the filter and `ST_Distance` as the sort key (metres; API returns km, rounded to 3 decimals). Ties are broken by `id` so pagination is stable.
- Schema is managed by numbered raw SQL files in `backend/migrations/` (no Alembic yet); never use `Base.metadata.create_all`.
- Protected routes use `Depends(get_current_user)` from `app/deps.py` (401 on missing/invalid token). Endpoints that need a complete profile use `Depends(require_complete_profile)` (403).
- Literal routes (`/discover`, `/mine`, `/incoming`, `/outgoing`) must be declared before the `/{id}` route in the router.
- Errors are raised as `HTTPException` (`{"detail": "..."}`). `app/core/errors.not_implemented` still exists for future stubs (returns 501).
- Pagination is `limit` (default 20, max 100) and `offset`; list responses are `{items, total, limit, offset}`.
- Money = JSON number (INR). Phone validation in API is India-only (+91); DB check is generic E.164.
- Settings come from `backend/.env` via `app/config.py` (`settings`); run uvicorn/pytest from `backend/`.
- Dates that mean "today" for users (slot start validation, "complete on/after start date") use the Indian Standard Time date (`resource_service._today_ist`), not the server's timezone.
- Concurrency rule: whenever code does "read, decide, then write" on shared rows, lock first with `select(...).with_for_update(key_share=True).execution_options(populate_existing=True)` (FOR NO KEY UPDATE; `populate_existing` forces a fresh read). Lock order is always slot, then booking. Catch SQLSTATE `23505` (unique violation) and `23P01` (exclusion violation) and map them to 409.
- Flutter conventions (Stage 4):
    - All HTTP goes through `ApiClient` (`lib/services/api_client.dart`); it returns decoded JSON or throws `ApiException` with a `kind` (`network`, `unauthorized`, `badRequest`, `validation`, `tooManyRequests`, `server`, `other`). The UI shows localised messages chosen by `kind` (`apiErrorMessage` in `widgets/error_banner.dart`), never the server's English `detail`.
    - A 401 on a request that carried a token triggers `authProvider.handleUnauthorized()` (clears the token, router goes to `/phone`).
    - Feature services wrap `ApiClient` (e.g. `AuthService`); providers live in `lib/providers/`, are `Notifier`/`NotifierProvider` based, and get dependencies from `core_providers.dart`.
    - Navigation is `go_router` with ONE global `redirect` in `router/app_router.dart` driven by `authProvider` (splash -> phone -> otp -> setup/* -> home). Screens never navigate after login/profile save; the redirect does it. New logged-in routes pass through the redirect untouched.
    - UI text always comes from `context.l10n.<key>` (ARB files in `lib/l10n/`); never hard-code user-visible strings. Add each new key to all three ARB files.
    - Design rules: single-focus screens built with `StepScaffold`, `BigButton` (64 px tall), `ChoiceCard` (88 px min), icons on every action, minimal text.
    - Language: chosen on the device (`localeProvider`, saved in `shared_preferences`), sent to the server as `language_pref` when the profile is saved. For users who finished setup, the server value wins at login.

## Completed Stages

(Tick a stage only after its manual steps and `python -m pytest` pass.)

- [x] Stage 0: Setup & Contracts
- [x] Stage 1: Auth
- [x] Stage 2: Listings & Discovery
- [x] Stage 3: Bookings & Ratings (code and `tests/test_bookings.py` delivered; tick after `python -m pytest -v` passes and the manual checklist is done)
- [x] Stage 4: Flutter Skeleton & Auth (`flutter analyze` clean; OTP checklist passed on a physical phone via `adb reverse tcp:8001 tcp:8001` + `--dart-define=API_BASE_URL=http://localhost:8001/api/v1`)
- [ ] Stage 5: Discovery/Booking Screens
- [ ] Stage 6: Integration Pass
- [ ] Stage 7: Polish
- [ ] Stage 8: Testing & Demo Prep

## Files Created So Far (update after every stage)

```text
.gitignore
docker-compose.yml
PROJECT_CONTEXT.md
API_CONTRACT.md
backend/.env.example
backend/requirements.txt
backend/pytest.ini
backend/migrations/001_init.sql
backend/tests/test_auth.py
backend/tests/test_resources.py
backend/tests/test_bookings.py
backend/app/__init__.py
backend/app/main.py
backend/app/config.py
backend/app/db.py
backend/app/deps.py
backend/app/core/__init__.py
backend/app/core/errors.py
backend/app/models/__init__.py
backend/app/models/user.py
backend/app/models/resource.py
backend/app/models/availability_slot.py
backend/app/models/booking.py
backend/app/models/rating.py
backend/app/models/otp_code.py
backend/app/schemas/__init__.py
backend/app/schemas/enums.py
backend/app/schemas/common.py
backend/app/schemas/auth.py
backend/app/schemas/user.py
backend/app/schemas/resource.py
backend/app/schemas/slot.py
backend/app/schemas/booking.py
backend/app/schemas/rating.py
backend/app/routers/__init__.py
backend/app/routers/auth.py
backend/app/routers/users.py
backend/app/routers/resources.py
backend/app/routers/slots.py
backend/app/routers/bookings.py
backend/app/routers/ratings.py
backend/app/services/__init__.py
backend/app/services/geo_service.py
backend/app/services/sms_service.py
backend/app/services/otp_service.py
backend/app/services/auth_service.py
backend/app/services/user_service.py
backend/app/services/resource_service.py
backend/app/services/booking_service.py
backend/app/services/rating_service.py
frontend/pubspec.yaml
frontend/l10n.yaml
frontend/android/app/src/main/AndroidManifest.xml
frontend/lib/main.dart
frontend/lib/config/app_config.dart
frontend/lib/theme/app_theme.dart
frontend/lib/l10n/app_en.arb
frontend/lib/l10n/app_hi.arb
frontend/lib/l10n/app_te.arb
frontend/lib/l10n/l10n.dart
frontend/lib/models/app_user.dart
frontend/lib/models/auth_session.dart
frontend/lib/models/profile_draft.dart
frontend/lib/services/api_client.dart
frontend/lib/services/api_exception.dart
frontend/lib/services/token_storage.dart
frontend/lib/services/auth_service.dart
frontend/lib/providers/core_providers.dart
frontend/lib/providers/auth_provider.dart
frontend/lib/providers/locale_provider.dart
frontend/lib/providers/profile_draft_provider.dart
frontend/lib/router/app_router.dart
frontend/lib/widgets/big_button.dart
frontend/lib/widgets/step_scaffold.dart
frontend/lib/widgets/choice_card.dart
frontend/lib/widgets/language_options.dart
frontend/lib/widgets/error_banner.dart
frontend/lib/screens/splash_screen.dart
frontend/lib/screens/phone_screen.dart
frontend/lib/screens/otp_screen.dart
frontend/lib/screens/setup_language_screen.dart
frontend/lib/screens/setup_name_screen.dart
frontend/lib/screens/setup_role_screen.dart
frontend/lib/screens/setup_place_screen.dart
frontend/lib/screens/home_screen.dart
```

(`frontend/test/widget_test.dart` from `flutter create` was deleted. Generated files in `frontend/lib/l10n/generated/` are produced by `flutter pub get`; do not edit them.)

Stage 2 touched: `geo_service.py` (added `geog_point`), `resource_service.py` (fully implemented), `routers/resources.py`, `routers/slots.py`, `API_CONTRACT.md` (v0.3), and the new `tests/test_resources.py`. No schema changes.

Stage 3 touched: `schemas/booking.py` (added `BookingRespond`), `services/booking_service.py` and `services/rating_service.py` (fully implemented), `routers/bookings.py`, `routers/ratings.py`, `routers/users.py` (removed the 501 ratings stub), `API_CONTRACT.md` (v0.4), and the new `tests/test_bookings.py`. No schema changes (`001_init.sql` already had the needed index and constraints). `schemas/enums.BookingRole` is now unused; leave it or delete it later.

Stage 4 touched: only `frontend/` plus this file. No backend, schema or API contract changes. The Android manifest got the `INTERNET` permission, `usesCleartextTraffic="true"` (DEV ONLY) and the label "KhetConnect".

## Key Decisions Made

- FastAPI over Express: best PostGIS tooling (GeoAlchemy2/Shapely), Pydantic gives validation + auto Swagger docs that mirror the contract, less boilerplate for a solo dev, Python is handy for future matching/pricing logic.
- Sync SQLAlchemy 2.0 + psycopg2 for simplicity; revisit async only if needed.
- Raw SQL migrations as source of truth; ORM models mirror them (`spatial_index=False` because the migration creates GiST indexes).
- VARCHAR + CHECK instead of Postgres ENUM types (easier to change).
- UUID primary keys.
- Single `location geography(Point,4326)` column replaces separate lat/lng.
- Added 6th table `otp_codes`; OTPs stored as HMAC-SHA256 (keyed with JWT_SECRET, bound to the phone) with 300 s expiry, 5-attempt limit, 30 s resend cooldown, single use, newest-OTP-only.
- JWT access token only (30-day expiry, claims sub/iat/exp, HS256, algorithm pinned on decode), no refresh token yet.
- Role stays a single enum `farmer|provider|both` (not a list); `both` covers dual-role users, no migration needed.
- `PUT /users/me` and `PATCH /users/me` are the same partial update; omitted/null = unchanged; phone number is not editable. `PUT /resources/{id}` is likewise an alias of `PATCH`.
- SMS is behind the `SMSGateway` interface (`services/sms_service.py`); `console` stub for dev; real providers register via `register_gateway()` and `SMS_PROVIDER`. Auth logic never changes.
- Missing token -> 401 (HTTPBearer with `auto_error=False`), not FastAPI's default 403.
- Contact reveal: the other party's phone appears in a Booking only after status is accepted/completed.
- Resources are soft-deleted (`is_active=false`); deleting an already inactive resource is idempotent (204); inactive resources are visible to their owner only.
- Discovery is `GET /resources/discover` (`ST_DWithin` filter, `ST_Distance` sort, id tie-break, limit/offset, `total` from a second COUNT with the same WHERE). The radius boundary is inclusive. Own listings, inactive listings and listings of owners whose role is `farmer` are excluded. Optional filters: `type`, `subtype`, `max_daily_rate`, `available_from`/`available_to` (one unbooked slot must fully cover the range).
- Slots live under `/resources/{id}/availability`; the list shows booked and free slots by default (`only_available=false`). Overlapping slots are rejected by the DB exclusion constraint (SQLSTATE 23P01 becomes 409), which is race-free.
- Subtypes are normalised to lower_snake_case on write and on filter. Slot start dates are validated against the IST date.
- Changing role to `farmer` does not delete or deactivate listings; they are hidden from discovery until the role is `provider` or `both` again.
- (Stage 3) Booking routes: `POST /bookings`, `GET /bookings/incoming|outgoing`, `PATCH /bookings/{id}/respond` (`accept`/`reject`), `PATCH .../complete`, `PATCH .../cancel`. Replaces the earlier explicit `POST /accept|reject` design; no frontend existed, so no aliases were kept.
- (Stage 3) Double-booking prevention has two layers: (1) `SELECT ... FOR NO KEY UPDATE` on the slot row serialises create/accept/reject/cancel/complete (lock order: slot, then booking; `populate_existing` so the re-read after waiting is fresh); (2) the partial unique index `uq_bookings_one_accepted_per_slot` rejects a second accepted/completed booking, unique-violation SQLSTATE 23505 is mapped to 409. The plain-language explanation for the viva is the docstring at the top of `services/booking_service.py`.
- (Stage 3) Many `pending` requests may exist for one slot (farmers ask, provider chooses); accepting auto-rejects the rest. The same requester cannot hold two pending/accepted requests for one slot (409).
- (Stage 3) Either party can mark a booking `completed`, only from `accepted` and only on/after `slot.start_date` (IST). Owner cannot cancel a pending request (must reject). Completed bookings keep the slot `is_booked=true`.
- (Stage 3) Ratings: one per rater per booking (UNIQUE constraint -> 409), only on `completed` bookings, only by the two parties; rated user is the other party. `trust_score` = plain `AVG(score)` of all ratings received (2 decimals), `rating_count` = number of ratings, recomputed in the same transaction after locking the rated user's row with FOR NO KEY UPDATE (plain FOR UPDATE could deadlock with the foreign-key locks when two users rate each other simultaneously).
- (Stage 4) Riverpod 3 for state management (not Provider/BLoC): least boilerplate, testable, matches the earlier proposal. go_router for navigation with a single auth-driven redirect. dio for HTTP.
- (Stage 4) Folder layout follows the stage prompt (`lib/screens|widgets|services|models|providers`) plus `config/`, `theme/`, `l10n/`, `router/`; this replaces the earlier planned `core/` + `features/` layout.
- (Stage 4) Auth screen flow: Splash (restores token, `GET /users/me`) -> Phone (+91 fixed, 10 digits starting 6-9) -> OTP (6 digits, auto-submits, 30 s resend countdown) -> Profile setup as four single-focus screens (language, name, role, village+district, then ONE `PATCH /users/me`) -> Home. Existing users with name and district set skip setup.
- (Stage 4) The app treats a profile as needing setup when `name` or `district` is missing (`AppUser.needsProfileSetup`). The server flag `profile_complete` additionally needs a location, which the app collects in Stage 5 (before listing resources or booking). Until then `profile_complete` stays false.
- (Stage 4) JWT is stored in `flutter_secure_storage` and cached in `ApiClient.authToken` in memory. If a token exists but the server is unreachable at start, the splash screen shows a retry button (the token is kept); a 401 clears the token and returns to login.
- (Stage 4) Android dev traffic is plain http, so the manifest sets `usesCleartextTraffic="true"`. Remove it when the backend is on https.

## Known Issues / TODO

- Privacy: API currently returns exact resource lat/lng to other users (including `/resources/discover`); consider rounding to ~1 km for non-owners.
- SMS: only the console stub exists. Production needs DLT registration (sender ID + template) with the SMS provider (MSG91 assumed, not final); implement it as an `SMSGateway` subclass.
- No per-IP rate limiting on OTP endpoints yet (only per-phone cooldown/attempts).
- OTP attempt counter and cooldown are not atomic under heavy concurrency (fine for current scale).
- No cleanup job for old `otp_codes` rows.
- Trust score is a plain average, so one 5-star rating gives a 5.00 trust score. A Bayesian average (pull toward the global mean until a user has several ratings) is a possible later change; it would only touch `rating_service.recalc_trust_score`.
- Labor capacity (number of workers) is only free text in `capacity_note`.
- No photos, push notifications, payments, or chat (out of scope for now).
- No automatic expiry: a `pending` request for a slot that has passed stays `pending`; an `accepted` booking nobody completes stays `accepted`. Consider a background job later.
- `to_booking_out` loads related rows one by one (fine for page sizes of 20-100; use joins if it ever gets slow).
- Flutter: Hindi and Telugu strings are first-pass translations and need review by a native speaker. Offline handling is minimal (splash retry + "no internet" messages); no request queueing or caching yet.
- Flutter: the app language list is en/hi/te, while the backend accepts more `language_pref` codes. A saved code outside en/hi/te is ignored by the app.
- Flutter: the profile draft (`profileDraftProvider`) is not reset on logout; the next login on the same device pre-fills the previous answers if setup is incomplete. Minor.
- Flutter: Stage 5 must collect the user's location (needs a location package and Android permissions) before listing resources or booking, because the backend requires a complete profile (name, district, location) for those.
- Tests: `test_auth.py` (Stage 1), `test_resources.py` (Stage 2), `test_bookings.py` (Stage 3). DB-backed tests use real Postgres and clean up their own phone numbers; `test_bookings.py` uses numbers starting `+9199999` and deletes every user/booking/resource under that prefix before and after each test.
- `test_resources.py` also deletes the manual-test accounts `+919876500001/2` (and their listings) and assumes no other listings within about 10 km of (17.385, 78.4867). Do not run it against a database with real data.
- The radius boundary test uses a 1 mm tolerance (`d + 0.001`) because `ST_Distance` and `ST_DWithin` can differ in the last float bits; the exact `d`, `d + 1 m` and `d - 1 m` semantics are asserted with margins.
- The dev server runs on port 8001 on this machine because 8000 is blocked on Windows. The Flutter app already uses 8001 (`app_config.dart`); `API_CONTRACT.md` still names 8000 (and `10.0.2.2:8000`) as the default and can be tidied in a docs pass.
- No Alembic; add `002_*.sql` files by hand for schema changes.
- `db.py` and `config.py` include `uuid_pk` and `cors_origins_list`. Don't replace them with a fresh version again without checking those two names.
- Stage 3 code assumes `AvailabilitySlot` (in `app/models/availability_slot.py`) has `id`, `resource_id`, `start_date`, `end_date`, `is_booked`.
- Tests run with `python -m pytest -v` from `backend/` 55 passing before Stage 3.