# EventPulse — Analysis (Phase 1)

## Resource access status

| Resource | Status |
|---|---|
| SRS (Google Docs) | ✅ Read in full (9 sections, all requirements extracted below) |
| UI design (Google Drive file) | ❌ Inaccessible from the build environment (HTTP 500 / no network route). **No design was copied or claimed.** |

Because the design file could not be opened, the visual identity was built
from a professional event/ticketing design system (indigo + amber, Poppins/
Inter, 4pt spacing grid, 16px card radius). All tokens live in
`lib/core/theme/` so the theme can be matched to the reference design by
editing **one file** (`app_colors.dart`) — no screen changes needed.
Please share the design as PDF/PNG exports and the theme will be aligned.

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

## Design system (inferred, centralized)

| Token | Value | Location |
|---|---|---|
| Primary | `#5B4BDB` indigo | `app_colors.dart` |
| Primary dark / gradient | `#3D2FB8` → `#6D5DF6` | `app_colors.dart` |
| Accent | `#F59E0B` amber | `app_colors.dart` |
| Background / surface | `#F6F7FB` / white | `app_colors.dart` |
| Headings / body | Poppins / Inter (Google Fonts) | `app_text_styles.dart` |
| Card radius / button radius | 16 / 12 | `app_dimensions.dart` |
| Button height / field height | 52 / 56 | `app_dimensions.dart` |
| Bottom nav height | 72 (+ safe area) | `app_dimensions.dart` |
| Spacing | 4pt grid (4/8/12/16/20/24/32) | `app_dimensions.dart` |

## Screen inventory (31 screens)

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
- **Security:** RLS deny-by-default + server-side checks; anon key only in
  client (service-role key stays in Edge Function secrets)
