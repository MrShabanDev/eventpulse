# EventPulse — QA report

## Status

**In progress; not production acceptance.** Flutter checks run in GitHub Actions because the workspace has no local Flutter SDK. There is no configured Supabase/Firebase project or physical device here. A passing debug build, mocked service, synthetic widget image or isolated database fixture does not prove a deployed workflow.

## Recorded evidence

| Check | Result and scope |
|---|---|
| Latest full verification | [Actions run 48821429154](https://github.com/MrShabanDev/eventpulse/actions/runs/48821429154) (`d684df8`) passed all six jobs: Dart/Flutter analysis and tests, PostgreSQL fixtures and controlled races, isolated PostgREST integration, mocked Edge Functions, offline visual/QR checks, and Android debug and **unsigned** release builds. No hosted services or physical devices were used. |
| Screens 06–10 redesign | [Actions run 48811885218](https://github.com/MrShabanDev/eventpulse/actions/runs/48811885218) (`9d54cac`) passed all five jobs, including Android debug and **unsigned** release builds. Five 1170 × 2532 offline widget captures from this commit were individually compared and refined; see the [scoped review](SCREENS_06_10_REDESIGN.md) and [capture gallery](visual-review/target-06-10/index.html). This is not physical-device, live-backend or user acceptance; check the latest branch run for later changes. |
| Earlier all-green run | [Actions run 48502851560](https://github.com/MrShabanDev/eventpulse/actions/runs/48502851560) passed Flutter analysis/tests, PostgreSQL fixtures and eight controlled races, nine mocked Edge tests, nine offline visual samples with independent QR decoding, and Android debug and **unsigned release** builds on `8b3b90b`. No private backend configuration or device was used; check the latest branch run for later scanner-receipt changes. |
| Prior CI correction | Earlier runs `48473295742` and `48473451081` failed the new concurrency step because the pinned psycopg wheel did not support the runner's Python. The pin was corrected; [run 48473607172](https://github.com/MrShabanDev/eventpulse/actions/runs/48473607172) passed all jobs on `caec4b7`. |
| PostgreSQL fresh schema and upgrade | The fixture applies the fresh schema and upgrade, then tests signup/RLS, storage stubs and RPCs. Locally, expanded scanner-outcome checks passed for valid, invalid, already-used, wrong-event, unassigned and cancelled-event cases. A second disposable database tests a representative early migration snapshot, legacy data, duplicate-reminder and invalid-setting preflights, repeat upgrade and sequential behavior. Auth, Storage and other Supabase-managed services are stand-ins. |
| Isolated PostgREST integration | The passing run exercises the real Dart repositories against disposable PostgreSQL and PostgREST with synthetic JWTs. It checks approved-event, category and venue searches; quoted/reserved characters, a literal backslash and an injection-like query; ticket ownership and the 100-item boundary; registration retry and capacity; and successful, repeated, wrong-event and unassigned scanner receipts. The latter two return no attendee details. This does not verify hosted Supabase Auth, Storage, Realtime or production configuration. |
| Target accessibility checks | The passing widget tests check named search and clear actions after text entry, selected navigation destinations, the disabled full-event action, registration/ticket actions, and Android 48-logical-pixel and labeled-tap-target guidelines in sampled 06–10 states. The shared search field retains a context-specific semantic label after typing. These automated semantics checks do not establish screen-reader usability, focus order, contrast or iOS/device accessibility. |
| Controlled database concurrency | Eight overlapping transactions passed locally on PostgreSQL 15.20 after the current changes. Tests observe the second session blocked by the first and cover competing registrations, duplicate registration, duplicate ticket scans, duplicate seat decisions, both registration/cancellation orders, shared token transfer and delivery claims. These are selected controlled interleavings, **not** hosted Supabase, stress, crash/retry or comprehensive race testing. |
| Edge Functions | Deno type-check and nine mocked handler tests passed locally after the current changes, including overlapping webhook claims and privacy-safe push content. Provider delivery and exactly-once behavior are not established. |
| Visual samples and QR | Nine synthetic widget screenshots rendered in the earlier CI run. The [side-by-side sample review](visual-review/index.html) records references, captures and differences. The [80-state checklist](VISUAL_CHECKLIST.md) classifies all 80 as BLOCKED for actual running-app visual acceptance; 71 were not captured at all. ZXing independently decoded a synthetic ticket, not a physical camera scan. |
| Local syntax | A parser check supplements CI; it is not Dart type analysis or executable QA. CI runs Flutter/Dart analysis and tests, including a formatter test under `America/Los_Angeles`. |

## Focused automated coverage

Tests cover shared components, theme/model parsing, validators, attendance percentages, onboarding, role navigation, notification filtering and session/disposal guards, poster paths, draft retry behavior, event creation, registration double-tap protection, organizer management, administrator decisions and scanner lifecycle using a fake platform. Additional fake-repository tests exercise authentication session races; see the latest branch run for their result. Selected compact-viewport widget tests cover screens 06–10 at 320 × 640 and 150% text scaling; this does **not** establish accessibility across the app.

## Not yet verified

- Android release signing and actual devices; iOS builds, supported screen sizes, large text across all screens, contrast, screen readers and visual comparison against all 80 states.
- Real camera permission denial/recovery, scanner lifecycle, physical QR scans, verification latency and offline behavior.
- Hosted Supabase Auth/deep links, migration history/upgrades, PostgREST, Storage permissions/signing, Realtime and webhooks.
- Real Resend/FCM delivery, multiple devices, scheduler operation, retry behavior and concurrent duplicate deliveries.
- Hosted/database stress, other interleavings, security/adversarial and performance tests.
- Public approved-event page, standalone poster-to-gallery save, native calendar/share, retention/deletion processing, backups and a restore drill.

See the [audit report](../AUDIT_REPORT.md), [implementation status](IMPLEMENTATION_REPORT.md) and [README setup](../README.md) for findings, deployment prerequisites and known gaps.
