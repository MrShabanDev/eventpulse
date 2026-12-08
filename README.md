# EventPulse — Event Management & Smart Ticketing Platform

A complete Flutter application for discovering events, registering for free
events, issuing QR tickets, verifying attendance online, and managing the
whole platform with four roles: **Attendee, Organizer, Volunteer, Admin**.

Built from the EventPulse SRS (Release 1.0) with a **Supabase** backend
(auth, PostgreSQL, storage, realtime, Edge Functions) and **Firebase Cloud
Messaging** for push notifications.

> **Design note:** The Google Drive design file could not be opened from the
> build environment, so the app uses a professional, centralized design
> system (indigo + amber, Poppins/Inter). All colors live in
> `lib/core/theme/app_colors.dart` — share the design as PDF/PNG and the
> theme can be matched exactly by editing that one file. See
> `docs/ANALYSIS.md` and `docs/RTM.md`.

---

## 1. Project overview

| Item | Detail |
|---|---|
| App name | EventPulse |
| Purpose | Centralized event discovery, free registration, QR ticketing, online check-in, organizer reports, admin moderation |
| Frontend | Flutter + Dart (null-safe, Material 3) |
| State | Riverpod |
| Navigation | go_router (auth + role guards) |
| Backend | Supabase (Auth, PostgreSQL, Storage, Realtime, Edge Functions) |
| Push | Firebase Cloud Messaging |
| QR | qr_flutter (generate), mobile_scanner (scan) |

### Main features

- Attendee/organizer registration, login, password reset, profile editing
- Event drafts → admin approval workflow (with rejection reasons + resubmit)
- Search + category filtering of approved events
- Free registration with server-enforced capacity and duplicate prevention
- Unique QR ticket per registration (opaque code, no personal data)
- Volunteer online ticket scanning with single-check-in guarantee
- Additional-seat requests (2–3 seats) with admin approval
- In-app notifications + FCM push + confirmation emails
- Shareable event links, poster sharing, add-to-calendar
- Attendance reports with the SRS formula (1 decimal, N/A when empty)
- Optional attendee feedback, event reporting, admin user/category/
  settings/audit management

---

## 2. Requirements

| Tool | Version |
|---|---|
| Flutter SDK | 3.22 or newer |
| Dart | 3.3 or newer (bundled with Flutter) |
| Android Studio / Xcode | Latest stable (for Android/iOS builds) |
| Supabase account | Free tier is enough to start |
| Firebase account | Free (only needed for push notifications) |

Check your setup:

```bash
flutter --version
flutter doctor
```

---

## 3. Installation

```bash
# 1. Clone the repository
git clone https://github.com/MrShabanDev/eventpulse.git
cd eventpulse

# 2. Generate the platform folders (android/, ios/) — required once,
#    because they are produced by the Flutter SDK, not committed.
flutter create --platforms=android,ios .

# 3. Install dependencies
flutter pub get

# 4. Run (with your Supabase credentials — see Section 4)
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

> Without the `--dart-define` flags the app still launches and shows a
> **Setup Required** screen explaining what to do. Nothing crashes.

---

## 4. Backend setup (Supabase)

### Why Supabase?

The SRS (§2.4, §3.1) mandates Supabase: PostgreSQL fits the relational
model (users, events, registrations, tickets, check-ins), RLS enforces
role/ownership rules server-side, and Edge Functions handle sensitive
operations. Firebase is used **only** for push delivery (FCM), never as
the database or auth system.

### Step-by-step

1. **Create a project** at [supabase.com](https://supabase.com) → New project.
2. **Run the schema:** Dashboard → SQL Editor → New query → paste the whole
   contents of `supabase/schema.sql` → Run.
   This creates all tables, constraints, RPC functions, RLS policies, the
   `posters` storage bucket, realtime publication and default settings.
3. **Create your first admin:**
   - Dashboard → Authentication → Users → Add user (email + password).
   - SQL Editor → run:
     ```sql
     update public.profiles set role = 'admin'
      where email = 'your-admin-email@example.com';
     ```
   Admins are **never** created through public registration (FR-ACC-03).
4. **Copy your credentials:** Dashboard → Settings → API → copy the
   **Project URL** and **anon public** key.
5. **Run the app** with those values (Section 3, step 4).

### Security rules (already in schema.sql)

- Row Level Security is **deny-by-default** on every table.
- Sensitive operations (registration, verification, approvals, cancel)
  run as transactional RPCs with server-side authorization checks.
- The **anon key** is safe in the mobile app. The **service-role key**
  must NEVER be put in the app or in git — it belongs only in Edge
  Function secrets.

### Storage

- Bucket `posters` (public) holds event poster images (JPG/PNG/WebP, ≤5 MB).
- Unapproved-event posters should be served via signed URLs in production
  (NFR-PRV-03) — the bucket policy in `schema.sql` is the starting point.

### Edge Functions (email + push)

```bash
# Optional but recommended
supabase functions deploy send-registration-email
supabase functions deploy send-push-notification
```

Set secrets in Dashboard → Edge Functions → Secrets:

| Secret | Purpose |
|---|---|
| `EMAIL_API_KEY`, `EMAIL_FROM` | Transactional email (OD-04 — pick a provider) |
| `FCM_SERVICE_ACCOUNT_JSON` | Firebase service account for FCM sends |

Email/push failures never roll back a completed registration (NFR-REL-04).

### Firebase (push notifications)

1. Create a Firebase project and add an Android app (`com.eventpulse.app`).
2. Place `google-services.json` in `android/app/`.
3. Run `flutterfire configure` (or add the file manually) — the app
   initializes Firebase defensively, so push is optional for development.

### Password reset deep link

- In Supabase → Authentication → URL Configuration, add redirect URL:
  `eventpulse://reset-password`
- On Android, add this intent filter to `AndroidManifest.xml` inside
  `<activity android:name=".MainActivity">`:
  ```xml
  <intent-filter android:autoVerify="false">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="eventpulse" android:host="reset-password" />
  </intent-filter>
  ```

### Backups & recovery (NFR-REC)

- Enable scheduled backups / point-in-time recovery in Supabase Dashboard
  (plan-dependent). Test restoration before release (AC-25).
- Poster files live in Storage — confirm whether your plan covers them or
  add separate storage backups (NFR-REC-04).

---

## 5. Project structure

```
lib/
  main.dart                  App entry (Firebase + Supabase init, router)
  core/
    config/                  AppConfig (--dart-define credentials)
    theme/                   Colors, text styles, dimensions, Material theme
    utils/                   Validators, formatters, Result, extensions
    services/                Connectivity, push, calendar, share, image
  models/                    Domain models + enums (profiles, events, tickets…)
  repositories/              Supabase data access (one per aggregate)
  providers/                 Riverpod state (auth, data, UI)
  routing/                   go_router routes + auth/role guards
  widgets/
    common/                  AppButton, AppTextField, EventCard, states,
                             dialogs, CustomBottomNavigationBar (single!)
  screens/
    auth/                    Login, Register, Forgot/Reset password
    attendee/                Home, details, register, tickets, feedback…
    organizer/               My events, create/edit, manage, reports…
    volunteer/               Assigned events, scanner
    admin/                   Dashboard, review, users, categories…
    common/                  Notifications, profile, settings, help…
    shells/                  RoleShell (one bottom nav for all roles)
supabase/
  schema.sql                 Tables, RPCs, RLS, storage, realtime
  seed.sql                   Admin promotion guide
  functions/                 Email + push Edge Functions
test/                        Unit + widget tests
docs/                        Analysis, traceability matrix
```

---

## 6. Running the application

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

**First-run checklist:**

1. Sign up as an **organizer** → create an event → submit for review.
2. Promote a user to **admin** (Section 4) → approve the event.
3. Sign up as an **attendee** → register → get your QR ticket.
4. Assign a **volunteer** (organizer → Manage → Volunteers) → scan the QR.
5. Check the **attendance report** (organizer) and **audit log** (admin).

---

## 7. Testing

```bash
flutter pub get
dart format .
flutter analyze
flutter test
```

Tests cover validators, models, the attendance-percentage formula
(FR-RPT-04), and widget rendering (buttons, event card, bottom nav,
empty state). Backend flows (registration, verification, approvals) are
verified against a live Supabase project — see the checklist above.

---

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| App shows "Setup Required" | Pass `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...` |
| `flutter run` fails: no `android/` folder | Run `flutter create --platforms=android,ios .` once |
| Sign-in fails with "Invalid login credentials" | Confirm the user exists in Supabase → Authentication → Users |
| "permission denied" on tables | RLS is on — make sure `schema.sql` ran fully; check the user's profile row exists |
| Events list is empty | Events must be **approved** by an admin before appearing |
| Scanner shows "No internet connection" | Verification is online-only in Release 1.0 (BR-11) |
| Push notifications don't arrive | Add `google-services.json`, deploy the push Edge Function, check the profile's `fcm_token` |
| Password reset email doesn't arrive | Check Supabase → Authentication → URL Configuration + email provider settings |

---

## 9. Final integration checklist

- [ ] `flutter create --platforms=android,ios .` run once
- [ ] Supabase project created and `supabase/schema.sql` executed
- [ ] Admin user created (Dashboard) and promoted via SQL
- [ ] App run with `--dart-define` Supabase URL + anon key
- [ ] `google-services.json` added (for push)
- [ ] Edge Functions deployed + secrets set (email/push)
- [ ] Password-reset redirect URL configured (`eventpulse://reset-password`)
- [ ] Backups enabled and restoration tested
- [ ] `flutter analyze` and `flutter test` pass

---

## 10. Documentation

- `docs/ANALYSIS.md` — resource analysis, design system, screen inventory
- `docs/RTM.md` — requirement-by-requirement traceability matrix
- `supabase/schema.sql` — full database design with comments
