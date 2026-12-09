# EventPulse — QA report

## Status

**In progress; not a production sign-off.** This workspace does not have a local Flutter/Dart SDK, a configured Supabase/Firebase project or a physical device. Flutter checks therefore run in GitHub Actions. Parser-only checks and mocked services are not substitutes for running the app.

## Recorded evidence

| Check | Result and scope |
|---|---|
| Previous committed Flutter analysis/tests | [Actions run 48384455093](https://github.com/MrShabanDev/eventpulse/actions/runs/48384455093) passed on commit `78907d5`. This predates the latest event workflow changes. |
| Event workflow changes | [Actions run 48389865823](https://github.com/MrShabanDev/eventpulse/actions/runs/48389865823) passed Flutter analysis/tests, PostgreSQL fixture/upgrade and mocked Edge Function jobs on `056520b`. The initial run `48389279429` failed because a new widget test targeted the app-bar label rather than the button; the test was corrected. The scanner lifecycle change passed in [run 48390189727](https://github.com/MrShabanDev/eventpulse/actions/runs/48390189727). |
| Android debug build | The first build in [run 48390646400](https://github.com/MrShabanDev/eventpulse/actions/runs/48390646400) failed because `app_links` 6.4.1 requires a newer Flutter Gradle integration. After pinning 6.3.3, [run 48391238022](https://github.com/MrShabanDev/eventpulse/actions/runs/48391238022) passed the debug build and all other jobs on `ce04c5b`. No private backend configuration or real device was used; check the latest branch run for subsequent changes. |
| PostgreSQL fresh schema and upgrade | Run 48389279429 passed a fresh schema plus a representative early migration snapshot, legacy poster/preference data, duplicate-reminder and invalid-setting preflights, repeat upgrade and sequential policy/RPC checks. Auth and Storage are stubs; no hosted Supabase or simultaneous transactions were tested. |
| Edge Functions | Deno type-check and five mocked handler tests passed locally and in run 48389279429. They test secret/config rejection, provider response handling and selected push/email cases, not real delivery or concurrency. |
| Dart syntax | The local syntax formatter/parser parsed 134 Dart files without syntax errors. It does not perform Dart type analysis or execute Flutter. |
| Design references | Eight supplied boards were inspected and placed in the [canvas](DESIGN_CANVAS.html). They are reference images, not app captures; no 80-screen visual acceptance test has been performed. |

## Focused automated coverage

The repository includes tests for shared components, theme/model parsing, validators, attendance percentages, onboarding, role navigation, notification filtering, poster path handling, event draft retry behavior, form loading/disposal, registration double-tap protection and administrator status filtering. The event workflow tests passed in run 48389865823; the subsequent scanner change passed analysis/tests in run 48390189727. The existing QR widget test checks widget presence and a semantic label; it does **not** independently decode the generated QR image.

## Not yet verified

- Android release signing/build and real-device behavior; iOS builds, screen sizes, large text, contrast, screen readers and visual comparison against all 80 states.
- Real camera permission denial/recovery, scanner lifecycle, QR decoding, verification latency and offline behavior.
- Hosted Supabase Auth/deep links, migration history/upgrades, PostgREST, Storage permissions/signing, Realtime and webhooks.
- Real Resend/FCM delivery, multiple devices, scheduler operation, retry behavior and concurrent duplicate deliveries.
- Simultaneous registrations, check-ins, administrative decisions and event changes; security/adversarial and performance tests.
- Public approved-event page, native calendar/share, retention/deletion processing, backups and a restore drill.

See [implementation status](IMPLEMENTATION_REPORT.md) and [README setup](../README.md) for deployment prerequisites and known gaps.
