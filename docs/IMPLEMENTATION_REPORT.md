# EventPulse — implementation status

This report describes code in this branch, not an acceptance or production-readiness certificate. The [SRS analysis](ANALYSIS.md), [requirements matrix](RTM.md) and [QA report](QA_REPORT.md) contain additional details. The supplied boards in the [design canvas](DESIGN_CANVAS.html) are **reference images**, not screenshots of the running application.

## Implemented code paths

| Area | Current implementation | Important limits |
|---|---|---|
| Design foundation | Batch 1 palette, bundled DM Sans, typography, spacing and reusable `EP*` controls; a shared Discover / Tickets / Notifications / Profile dock. | Selected screens have been redesigned; all 80 reference states have **not** been visually compared on a device. |
| Onboarding and account | Onboarding, role choice, sign-in/up, email confirmation/resend, recovery deep links, profile editing, preferences and deletion request. | Hosted Auth, actual deep links and deletion processing are unverified. The first admin is provisioned through trusted SQL, not an in-app create-admin flow. |
| Attendee | Discovery, categories, event details, registration review, tickets, feedback, reporting, sharing, calendar and in-app notifications. | A synthetic rendered QR was decoded independently; physical scanning, native share/calendar, Realtime and configured-backend flows require testing. The public approved-event page and a standalone poster-to-gallery download are not supplied. |
| Organizer | Event dashboard, three-step creation/edit, poster selection, management, attendance, volunteer assignment and seat requests. A form reuses its draft ID for retries after a lost create response or a later upload failure. | Row creation, Storage upload and submission are not one transaction. After leaving/restarting the form, check My events before creating another draft. Actual Storage and device picker behavior are unverified. |
| Volunteer | Assigned-event list, camera scanner and online verification outcomes. | Camera permissions, lifecycle, real QR scans and concurrent check-ins need device/hosted testing. Offline check-in is intentionally not supported. |
| Administrator | Dashboard, status-filtered event review, users, categories, seats, reports, settings and audit views. | The controls need hosted authorization/integration testing; some lists are bounded and need pagination. |
| Backend | Supabase RLS and transactional RPCs, private posters, notification preferences, reminder queue and server-only email/push webhooks with bounded delivery claims. | Isolated SQL tests include selected overlapping transactions. Live Auth, PostgREST, Storage, Realtime, delivery providers, cron, hosted concurrency and stress remain unverified. Claims reduce overlapping sends but cannot guarantee exactly-once delivery after an ambiguous provider response or expired lease. |

## Design reference map

The scoped [screens 06–10 redesign review](SCREENS_06_10_REDESIGN.md) documents its separate attachment/content boundary, Drive 01–05 styling references, 3× synthetic captures and remaining device/backend limitations.

The [self-contained canvas](DESIGN_CANVAS.html) groups the eight supplied boards and points to their corresponding implementation areas. Batches 1–3 cover discovery/tickets and account entry; batch 4 covers account states and event creation; batch 5 covers organizer management; batch 6 covers scanning; batches 7–8 cover administration and global states. A separate [nine-sample review](visual-review/index.html) pairs low-resolution synthetic widget captures with individual reference images and lists visible differences. The archive contains 80 states; this is not a complete comparison, device audit or pixel-level sign-off.

## Data and upgrade safety

`supabase/schema.sql` is for a fresh application schema. Versioned upgrades `20261208000001_upgrade_early_security.sql` and `20261208000002_privacy_and_event_integrity.sql` include preflights for conflicting reminders, invalid settings and conflicting or oversized push tokens; they do not silently reconcile existing conflicts. The latter removes direct client event deletion and uses an atomic token-binding RPC. The automated fixture tests one representative old migration snapshot, data preservation, selected preflight failures and repeat application, but this is not a test of every possible real deployment. Back up and rehearse upgrades against a restored copy; coordinate the client rollout because the token write API changes. See [README](../README.md#supabase-setup).

## Known release blockers

1. Configure a real Supabase project and verify all role journeys, RLS, Auth redirects, Storage, Realtime, webhooks, provider delivery and scheduled reminders.
2. Exercise the Android build on supported devices; test camera denial/lifecycle, real QR decoding, share/calendar, notifications and offline/error behavior. Test iOS separately if needed.
3. Test simultaneous registrations and scans on the hosted stack and under load, plus real delivery retries; perform a security review, performance testing, accessibility review and backup/restore drill.
4. Complete screen/state-by-screen/state visual comparison with the 80 supplied references. Some layouts and variants still differ.
5. Provide and verify the public event page, decide operational account-deletion handling and administrator provisioning, and implement pagination/multi-device notification support where required.
