# EventPulse — QA report

## Status

**In progress; not production acceptance.** Flutter checks run in GitHub Actions because the workspace has no local Flutter SDK. There is no configured Supabase/Firebase project or physical device here. A passing debug build, mocked service, synthetic widget image or isolated database fixture does not prove a deployed workflow.

## Recorded evidence

| Check | Result and scope |
|---|---|
| Recorded all-green run | [Actions run 48474139095](https://github.com/MrShabanDev/eventpulse/actions/runs/48474139095) passed Flutter analysis/tests, the expanded PostgreSQL fixture/upgrade and concurrency tests, mocked Edge Functions, nine offline visual samples with independent QR decoding, and an Android debug build on `d0de1da`. No private backend configuration or device was used; check the latest branch run for later changes. |
| Prior CI correction | Earlier runs `48473295742` and `48473451081` failed the new concurrency step because the pinned psycopg wheel did not support the runner's Python. The pin was corrected; [run 48473607172](https://github.com/MrShabanDev/eventpulse/actions/runs/48473607172) passed all jobs on `caec4b7`. |
| PostgreSQL fresh schema and upgrade | The fixture applies the fresh schema and upgrade, then tests signup/RLS, storage stubs and RPCs. Locally, expanded scanner-outcome checks passed for valid, invalid, already-used, wrong-event, unassigned and cancelled-event cases. A second disposable database tests a representative early migration snapshot, legacy data, duplicate-reminder and invalid-setting preflights, repeat upgrade and sequential behavior. Auth, Storage and other Supabase-managed services are stand-ins. |
| Controlled database concurrency | Six overlapping transactions passed locally on PostgreSQL 15.20 and in the `caec4b7` database job. Tests confirm that the second session is actually blocked by the first, then check competing last-seat registrations, duplicate registration, duplicate ticket scans, duplicate seat decisions and both registration/cancellation orders. These are selected controlled interleavings, **not** hosted Supabase, stress, crash/retry or comprehensive race testing. |
| Edge Functions | Deno type-check and five mocked handler tests passed. They cover secret/config rejection, provider response handling and selected push/email cases, not actual delivery or concurrent deduplication. |
| Visual samples and QR | Nine synthetic widget screenshots render in CI. The [side-by-side sample review](visual-review/index.html) records the references, captures and known differences; the [80-state checklist](VISUAL_CHECKLIST.md) tracks the other 71 states, which have not been compared. In the visual job, ZXing independently decoded the rendered ticket as the expected synthetic opaque code `EP-0123456789ABCDEF0123456789ABCDEF`. That is not a physical camera scan. |
| Local syntax | A parser check supplements CI; it is not Dart type analysis or executable QA. CI runs Flutter/Dart analysis and tests, including a formatter test under `America/Los_Angeles`. |

## Focused automated coverage

Tests cover shared components, theme/model parsing, validators, attendance percentages, onboarding, role navigation, notification filtering and session/disposal guards, poster paths, draft retry behavior, event creation, registration double-tap protection, organizer management, administrator decisions and scanner lifecycle using a fake platform. Additional fake-repository tests exercise authentication session races; see the latest branch run for their result. One event-creation widget test exercises a 320 × 640 viewport at 150% text scaling; this does **not** establish accessibility across the app.

## Not yet verified

- Android release signing/build and actual devices; iOS builds, supported screen sizes, large text across all screens, contrast, screen readers and visual comparison against all 80 states.
- Real camera permission denial/recovery, scanner lifecycle, physical QR scans, verification latency and offline behavior.
- Hosted Supabase Auth/deep links, migration history/upgrades, PostgREST, Storage permissions/signing, Realtime and webhooks.
- Real Resend/FCM delivery, multiple devices, scheduler operation, retry behavior and concurrent duplicate deliveries.
- Hosted/database stress, other interleavings, security/adversarial and performance tests.
- Public approved-event page, standalone poster-to-gallery save, native calendar/share, retention/deletion processing, backups and a restore drill.

See [implementation status](IMPLEMENTATION_REPORT.md) and [README setup](../README.md) for deployment prerequisites and known gaps.
