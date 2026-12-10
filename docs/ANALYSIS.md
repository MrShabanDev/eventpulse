# EventPulse — Analysis (Phase 1)

## Resource access status

| Resource | Status |
|---|---|
| SRS (Google Docs) | Read in nine fetched chunks; functionality takes precedence when design copy conflicts. |
| UI design archive | Retrieved through the connected Drive app and inspected: eight boards, 80 screen images, motion references and widget/token specifications. Original large archive/extracts are ignored by Git; downscaled reference boards are in `docs/design-canvas/`. |

The [batch-wise canvas](DESIGN_CANVAS.html) maps each supplied board to code and explicitly identifies incomplete visual and integration verification. Reference board thumbnails are not screenshots of the app.

## SRS summary

- **Product:** EventPulse — Event Management & Smart Ticketing Platform
- **Platform:** Single Flutter Android app, 4 roles (Attendee, Organizer,
  Volunteer, Administrator) with role-based sections
- **Backend (mandated by SRS §2.4/§3.1):** Supabase (Auth, PostgreSQL,
  Storage, Edge Functions, Realtime) + Firebase Cloud Messaging for push
- **Release 1.0:** free events only; no payments, no certificates, no
  offline scanning, no waitlist, no seat maps
- **Core flow:** organizer creates draft → submits → admin approves →
  attendee registers → unique QR ticket → volunteer scans online →
  single check-in → organizer reports

## Design system (Batch 1 master)

| Token | Value | Location |
|---|---|---|
| Abyss / Deep Teal / Teal | `#012F34` / `#024A4B` / `#067269` | `app_colors.dart` |
| Emerald / Aqua / Mint / Pale Mint | `#06BD9B` / `#49E3C7` / `#7AF8C5` / `#9CFBDF` | `app_colors.dart` |
| Background / surface | Mist `#F2FCFA` / White `#FFFFFF` | `app_colors.dart` |
| Typeface | Bundled DM Sans (OFL) | `app_text_styles.dart`, `assets/fonts/` |
| Buttons / fields / dock | 56 / 52 / 74 logical px; min touch 48 | `app_dimensions.dart` |
| Spacing | 4pt grid; reusable EP* cards, controls and states | `lib/widgets/ep/` |

The shared tokens are available across all eight batches, but only selected screen layouts have been individually redesigned. A [nine-state offline sample review](visual-review/index.html) records visible differences. No full 80-state or pixel-level comparison or device screenshot has been performed.

## Screen inventory (core workflows)

The supplied boards include 80 screens/states; this table groups the main executable workflows rather than asserting all visual variants are finished. Onboarding and welcome have since been added.

| # | Screen | Role | SRS |
|---|---|---|---|
| 1 | Splash | all | IF-UI-01 |
| 2 | Setup Required (no backend) | all | NFR-REL-06 |
| 3 | Login | all | FR-ACC-04 |
| 4 | Register (attendee/organizer) | guest | FR-ACC-01/02 |
| 5 | Forgot password | guest | FR-ACC-05 |
| 6 | Reset password (deep link) | guest | FR-ACC-05 |
| 7 | Home / discovery (search + filter) | attendee | FR-REG-01..04 |
| 8 | Event details | attendee | FR-REG-04 |
| 9 | Registration review + confirm | attendee | FR-REG-05/06 |
| 10 | Registration success + QR | attendee | FR-REG-10 |
| 11 | My Tickets | attendee | FR-REG-11 |
| 12 | Ticket detail (QR) | attendee | FR-TKT-03 |
| 13 | Feedback (optional) | attendee | FR-FBK-01 |
| 14 | Report event | attendee | FR-REG-12 |
| 15 | My Events | organizer | FR-EVT-05/06 |
| 16 | Create / edit event | organizer | FR-EVT-01..06 |
| 17 | Manage event hub | organizer | FR-EVT-13, FR-SHR, FR-RPT |
| 18 | Registrations / attendee list | organizer | FR-RPT-03 |
| 19 | Attendance report | organizer | FR-RPT-01..05 |
| 20 | Volunteers | organizer | FR-VOL-01/02 |
| 21 | Request additional seats | organizer | FR-SEA-01..04 |
| 22 | Organizer feedback view | organizer | FR-FBK-04 |
| 23 | Assigned events | volunteer | FR-VOL-03 |
| 24 | QR scanner + result | volunteer | FR-TKT-05..11 |
| 25 | Admin dashboard | admin | FR-ADM-01 |
| 26 | Event review queue | admin | FR-ADM-02 |
| 27 | Event review detail (approve/reject) | admin | FR-EVT-08/09 |
| 28 | Users (search/suspend) | admin | FR-ADM-03 |
| 29 | Categories | admin | FR-ADM-04 |
| 30 | Seat requests | admin | FR-SEA-05..08 |
| 31 | Reports / settings / audit log | admin | FR-ADM-05..07 |
| — | Notifications, Profile, Edit profile, Settings, Help, Delete account | all | FR-NTF-07, FR-ACC-06/07 |

## Architecture

- **State:** Riverpod (providers in `lib/providers/`)
- **Navigation:** go_router with auth + role guards (`lib/routing/`)
- **Data:** repository pattern over Supabase (`lib/repositories/`)
- **Sensitive ops:** transactional Postgres RPCs (`supabase/schema.sql`) —
  registration, verification, approvals, cancellation
- **Security:** RLS and server-side checks; anon key only in client. Policies and RPCs are exercised against isolated PostgreSQL stubs, but hosted Supabase and a production security review remain unverified.
