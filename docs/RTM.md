# EventPulse — Requirement Traceability Matrix

Status key: 🧩 Code path present, not verified end to end · 🧪 Some focused automated coverage (not proof of full requirement compliance) · ⚠️ Partial, blocked, or requires external configuration/testing. None of these symbols denotes production acceptance.

## Functional requirements

| ID | Requirement | Screen(s) / component | Status |
|---|---|---|---|
| FR-ACC-01 | Attendee registration | RegisterScreen, AuthRepository.signUp | 🧩 |
| FR-ACC-02 | Organizer registration | RegisterScreen (role picker) | 🧩 |
| FR-ACC-03 | Admin accounts protected (not public) | seed.sql + README (SQL promotion) | 🧩 |
| FR-ACC-04 | Sign in / out | LoginScreen, AuthNotifier | 🧩 |
| FR-ACC-05 | Password recovery | Forgot/Reset screens, Supabase reset email | ⚠️ |
| FR-ACC-06 | View/update profile | ProfileScreen, EditProfileScreen | 🧩 |
| FR-ACC-07 | Account deletion requests | AccountDeletionScreen, profiles.account_status | 🧩 |
| FR-ACC-08 | Roles + volunteer assignments enforced | Router guards + RLS + RPC checks | ⚠️ |
| FR-ACC-09 | Suspended accounts blocked | AuthNotifier.signIn + admin suspend | 🧩 |
| FR-EVT-01 | Create event drafts | Three-step CreateEventScreen + retry-safe draft ID while form is open | 🧩 |
| FR-EVT-02 | Event form fields | CreateEventScreen (all fields) | 🧩 |
| FR-EVT-03 | Poster upload (image) | ImageService + Storage bucket | ⚠️ |
| FR-EVT-04 | Validate event info before submit | Validators + submit_event_for_review RPC | 🧩 |
| FR-EVT-05 | Edit own Draft/Rejected events | CreateEventScreen (edit mode) | 🧩 |
| FR-EVT-06 | Submit for review | submit_event_for_review RPC | 🧩 |
| FR-EVT-07 | No public access before approval | RLS events_select + status flow | 🧩 |
| FR-EVT-08 | Admin approve/reject | EventReview screens + RPCs | 🧩 |
| FR-EVT-09 | Rejection reason required | Validators.rejectionReason + DB CHECK | 🧩 |
| FR-EVT-10 | Edit + resubmit rejected events | Edit flow (rejected allowed) | 🧩 |
| FR-EVT-11 | Decision records (admin + time) | event_reviews table + audit | 🧩 |
| FR-EVT-12 | Approved-event edit policy | Edit restricted to draft/rejected; cancel path | 🧩 |
| FR-EVT-13 | Authorized cancel | cancel_event RPC + confirm dialog | 🧩 |
| FR-EVT-14 | Cancel invalidates tickets | cancel_event RPC (tickets → invalidated) | 🧩 |
| FR-REG-01 | Approved upcoming events list | HomeScreen, listApproved | 🧩 |
| FR-REG-02 | Search by keyword | AppSearchBar + ilike query | 🧩 |
| FR-REG-03 | Filter by category | CategoryChip + category_id filter | 🧩 |
| FR-REG-04 | Event details display | EventDetailsScreen | 🧩 |
| FR-REG-05 | Register for free events | RegistrationScreen + RPC | 🧩 |
| FR-REG-06 | Review stored info before submit | RegistrationScreen review card | 🧩 |
| FR-REG-07 | One active registration per event | UNIQUE(event,attendee) + RPC idempotency; controlled duplicate-registration race in isolated PostgreSQL | 🧪 |
| FR-REG-08 | Server-side capacity validation | register_for_event (FOR UPDATE lock); controlled last-seat race in isolated PostgreSQL | 🧪 |
| FR-REG-09 | Stop when full/closed | isFull + date checks in RPC | 🧩 |
| FR-REG-10 | Confirmation + QR access | RegistrationSuccessScreen | 🧩 |
| FR-REG-11 | View own registrations/tickets | MyTicketsScreen | 🧩 |
| FR-REG-12 | Event reporting | ReportEventScreen + event_reports | 🧩 |
| FR-SEA-01 | Request seats at capacity | SeatRequestScreen | 🧩 |
| FR-SEA-02 | 2–3 seats policy | quantity CHECK (2,3) + UI chips | 🧩 |
| FR-SEA-03 | Reason required | Validators.seatReason + DB CHECK | 🧩 |
| FR-SEA-04 | No conflicting pending requests | partial UNIQUE index | 🧩 |
| FR-SEA-05 | Admin approve/reject requests | AdminSeatRequestsScreen + RPC | 🧩 |
| FR-SEA-06 | No capacity change before approval | decide_seat_request RPC | 🧩 |
| FR-SEA-07 | Capacity updated on approval | decide_seat_request RPC | 🧩 |
| FR-SEA-08 | Request + decision records | seat_requests table + audit | 🧩 |
| FR-TKT-01 | Unique QR ticket per registration | register_for_event (opaque EP- + 32 hex characters) | 🧩 |
| FR-TKT-02 | No personal info in QR | QR payload = ticket code only | 🧩 |
| FR-TKT-03 | View own QR ticket | QrTicketView; synthetic widget capture independently decoded, device scan unverified | 🧪 |
| FR-TKT-04 | Confirmation email (no QR in email) | send-registration-email Edge Function | ⚠️ |
| FR-TKT-05 | Volunteer scans assigned events | ScannerScreen + assignment check | ⚠️ |
| FR-TKT-06 | Server-side verification | verify_ticket RPC | 🧩 |
| FR-TKT-07 | Record check-in on success | verify_ticket RPC | 🧩 |
| FR-TKT-08 | Reject already-used tickets | status + UNIQUE check_ins | 🧩 |
| FR-TKT-09 | Reject invalid/cancelled/wrong-event | verify_ticket outcomes | 🧩 |
| FR-TKT-10 | Single check-in incl. simultaneous | UNIQUE(ticket_id) + exception handling; one controlled overlapping-scan fixture, hosted/device test pending | 🧪 |
| FR-TKT-11 | Offline → error, no check-in | ConnectivityService + outcome | ⚠️ |
| FR-VOL-01 | Assign volunteers | VolunteersScreen | 🧩 |
| FR-VOL-02 | Remove volunteers | VolunteersScreen | 🧩 |
| FR-VOL-03 | Volunteers see assigned events only | myAssignments + RLS | 🧩 |
| FR-VOL-04 | Scanning-only permissions | Assignment grants event scanning, not organizer/admin powers; existing account-role abilities remain | ⚠️ |
| FR-NTF-01 | Registration notification | RPC inserts notification row | 🧩 |
| FR-NTF-02 | Event reminders | enqueue_event_reminders RPC; trusted scheduler and delivery webhooks must be configured | ⚠️ |
| FR-NTF-03 | Event update notifications | Decision and cancellation notifications exist; approved-event update flow is not implemented | ⚠️ |
| FR-NTF-04 | Cancellation notifications | cancel_event RPC notifies all | 🧩 |
| FR-NTF-05 | Organizer decision notifications | approve/reject/seat RPCs notify | 🧩 |
| FR-NTF-06 | FCM push delivery | token registration + FCM handler; actual delivery unverified | ⚠️ |
| FR-NTF-07 | In-app notification list | NotificationsScreen + Realtime | ⚠️ |
| FR-NTF-08 | Delivery attempts recorded | delivery_attempts rows; retry/concurrent deduplication unverified | ⚠️ |
| FR-SHR-01 | Share/download poster | ShareService downloads approved poster to a native share sheet; standalone gallery save is not implemented or verified | ⚠️ |
| FR-SHR-02 | Shareable event link | optional publicEventLinkBase; hosted public page not included | ⚠️ |
| FR-SHR-03 | Link shows approved info | public page is not implemented/deployed | ⚠️ |
| FR-SHR-04 | Add to device calendar | CalendarService (add_2_calendar); native integration untested | ⚠️ |
| FR-RPT-01 | Total registrations | AttendanceReportScreen | 🧪 |
| FR-RPT-02 | Checked-in count | AttendanceReportScreen | 🧪 |
| FR-RPT-03 | Authorized attendee list | EventRegistrationsScreen | 🧩 |
| FR-RPT-04 | Attendance % formula (1 dp, N/A) | Formatters.attendancePercentage | 🧪 |
| FR-RPT-05 | Reports only for own events | RLS + organizer scoping | 🧩 |
| FR-FBK-01 | Rating + optional comment | FeedbackScreen (RatingStars) | 🧩 |
| FR-FBK-02 | Dismiss without effect | Skip button | 🧩 |
| FR-FBK-03 | No duplicate feedback | UNIQUE(event,attendee) | 🧩 |
| FR-FBK-04 | Organizer views feedback | OrganizerFeedbackScreen | 🧩 |
| FR-ADM-01 | Protected admin section | AdminDashboardScreen + guards | 🧩 |
| FR-ADM-02 | View/filter events by status | EventReviewScreen status filters + review detail | 🧩 |
| FR-ADM-03 | Search users + manage status | AdminUsersScreen | 🧩 |
| FR-ADM-04 | Manage categories | AdminCategoriesScreen | 🧩 |
| FR-ADM-05 | Review reported events | AdminReportsScreen | 🧩 |
| FR-ADM-06 | Platform settings | AdminSettingsScreen | 🧩 |
| FR-ADM-07 | Audit records | audit_records + AuditLogScreen | ⚠️ |

## Interface requirements

| ID | Requirement | Implementation | Status |
|---|---|---|---|
| IF-UI-01 | Navigation: discover/details/register/tickets/notifications/profile | go_router + RoleShell tabs | 🧩 |
| IF-UI-02 | Scanner shows assigned events only | VolunteerEventsScreen | 🧩 |
| IF-UI-03 | Role-based navigation | RoleShell per role | 🧩 |
| IF-UI-04 | Required fields + validation messages | Validators + Form | ⚠️ |
| IF-UI-05 | Loading/empty/success/error states | Loading/Empty/Error widgets | ⚠️ |
| IF-UI-06 | Only permitted functions shown | Router + RLS + conditional UI | ⚠️ |
| IF-HW-01 | Camera QR scanning + permission | mobile_scanner (permission prompt) | ⚠️ |
| IF-SW-01..08 | Supabase/FCM/email/calendar interfaces | Repositories + services + Edge Functions | ⚠️ |

## Non-functional requirements

| ID | Requirement | Implementation | Status |
|---|---|---|---|
| NFR-PRF-01..04 | Performance targets | Indexed queries, limited lists, denormalized counts; targets need stakeholder approval (OD-06) | ⚠️ |
| NFR-SEC-01..08 | Auth, RBAC, HTTPS, secrets, QR randomness, rate limiting, server validation | Supabase Auth + RLS + RPCs; anon key only; gen_random_bytes codes; rate limits need deployment configuration/verification | ⚠️ |
| NFR-REL-01..07 | Atomic capacity, single check-in, idempotent retry, safe errors | FOR UPDATE locks, UNIQUE constraints, idempotent RPCs, friendly errors | ⚠️ |
| NFR-USA-01..07 | Navigation, validation, states, readability, contrast, consistency, English | Design system + reusable widgets + responsive layouts | ⚠️ |
| NFR-CMP-01/02 | Android + screen sizes | Android scaffold present; supported OS/screen sizes need device verification | ⚠️ |
| NFR-MNT-01..05 | Separation of concerns, docs | Layered architecture + README/docs | 🧩 |
| NFR-PRV-01..05 | Minimal data, scoped access, private posters, deletion policy, no PII in QR | RLS scoping; private poster policies and opaque QR in code; hosted access/deletion processing unverified | ⚠️ |
| NFR-REC-01..04 | Backups + restore test | Supabase PITR/backups (plan-dependent) — see README | ⚠️ |

## Business rules

The isolated fixtures cover several rules, including approval, capacity, idempotent retry, seat decisions and single check-in. Selected overlapping transactions have also been tested with real PostgreSQL sessions; a complete hosted, load, concurrency and adversarial verification of BR-01..19 has not been performed. Do not treat this matrix as acceptance sign-off.

## Open decisions (SRS §15) — defaults chosen

| OD | Default in this build |
|---|---|
| OD-02 | Admins approve events only (not organizer accounts) |
| OD-03 | 2 or 3 seats per request; no total cap; admin approves full qty |
| OD-04 | Resend handler requires a verified sender, secret and webhook; delivery unverified |
| OD-07 | Feedback: 1–5 stars, optional comment, post-event, organizer-visible |
| OD-10 | Organizer uploads finished poster (JPG/PNG/WebP ≤5 MB), optional |
| OD-13 | Any registered user can be assigned as volunteer |
| OD-15 | Registration closes at event start; no attendee self-cancel UI |
| OD-17 | Email confirmation optional (Supabase setting); password ≥8 + letter + digit |
| OD-19 | Link base is configurable; the required public approved-event page is not supplied |
| OD-20 | Any signed-in user can report; admin resolves/dismisses |
| OD-22 | Settings: registration_open, max_seats_per_request, reminder_hours_before, feedback_enabled |
