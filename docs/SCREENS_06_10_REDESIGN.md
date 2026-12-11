# Screens 06–10: source and implementation map

## Source boundaries

- **Content and intended interactions:** only figures 06–10 in the attached `EventPulse_Batch1.html` (SHA-256 `a3e6eae7404209da209e614a9785bb3c67d2954b6881a347c1724cd6befae8e9`). The attachment is a static design document with no JavaScript; buttons and other interactions must be connected to the existing Flutter application rather than treated as working HTML functionality. Figures 01–05 from this attachment are excluded.
- **Visual and motion reference:** only the Google Drive Batch 1 `01_splash.png` through `05_registration_success.png`, its corresponding Batch 1 HTML, motion video and tokens JSON. Screens 01–05 are reference material and are not redesign targets.
- The references use DM Sans; Abyss `#012F34`, Deep Teal `#024A4B`, Teal `#067269`, Emerald `#06BD9B`, Aqua Mint `#49E3C7`, Mint `#7AF8C5`, Pale Mint `#9CFBDF`, Mist `#F2FCFA` and White `#FFFFFF`. The five-screen motion video is 7.96 seconds at 25 fps. The token file specifies staggered entrances, card movement, ring draws, 150 ms press feedback, a 12-second orbit loop and reduced-motion alternatives.
- Preserve the existing Supabase-backed event, registration and ticket operations. Sample names, events and counts in the attachment are illustrative, not production data. The existing shared `EPBottomNav` remains the only bottom-navigation component.

## Target mapping

| ID | Original purpose and content | Flutter target and data | Motion direction from Drive 01–05 | Status / evidence |
|---|---|---|---|---|
| 06 | Search; query, result count, category chips, event cards and main dock | Search route; existing approved-event search and category providers; cards open real event details | Search and results enter in a short stagger; selected chips and cards respond to interaction | Implemented; synthetic visual review complete, device review pending |
| 07 | No results; query, empty message, suggested categories, Browse all events, Clear search and main dock | Empty state of the search route; reset query/category or select a real category | Soft orbit/sparkle illustration, staged message and actions | Implemented; synthetic visual review complete, device review pending |
| 08 | Event full; event date, title, capacity, explanatory notice, organizer, free entry and disabled registration | Full-event variant of event details; current event data and capacity, with share/back retained | Dark hero, glass date, entrance and availability-ring draw | Implemented; synthetic visual review complete, device review pending |
| 09 | Review registration; event summary, full name, email, phone, university, department, free-entry notice, confirm and back | Existing registration route; current profile and event; existing transactional registration RPC | Staged header, event card, profile rows and actions; press feedback | Implemented; synthetic visual review complete, device review pending |
| 10 | Already registered; explanation, event summary, registration state, View my ticket, Back to event and main dock | Existing registration route's already-registered state; existing user's ticket and event | Success-style orbit/check, staged summary and actions | Implemented; synthetic visual review complete, device review pending |

The app must not claim a ticket is usable if its server status is used or invalidated. Email confirmation depends on the deployed notification configuration, so the UI must not promise delivery unconditionally. Device behavior, real backend integration, full-resolution renders and visual acceptance must be reported separately from synthetic widget tests.

## Review and limitations

The implementation uses a shared 12-second lifecycle-aware orbit, staggered finite entrances, animated selections and press feedback, a capacity-ring draw, registration-progress fills, fade/slide route transitions, and reduced-motion final states. The search field on Discover opens the new search route without changing Discover's visual design; the registration action now reaches the already-registered state when a current ticket exists. Registration and ticket-detail lookups are scoped to the signed-in user; the ticket destination resolves its ID directly rather than depending on the bounded ticket list. Registration and capacity are still enforced by the existing RPC, not by animation or UI state. The search filter quotes reserved PostgREST syntax. The filter, direct ticket query and registration RPC passed isolated PostgREST integration tests, but still require hosted integration testing.

## Individual visual review

The first lossless offline widget captures were rendered at 390 × 844 logical pixels and 3× pixel ratio. They were inspected individually against the Drive 01–05 reference screenshots, sampled motion frames and motion tokens. The full-state action bar initially expanded over the screen; a shared button layout fix and a regression assertion corrected it. A second 3× pass was inspected after the refinements below.

| Target | Comparison and refinement |
|---|---|
| 06 Search | Compared with 02's rounded search, mint borders, date blocks and category badges. Replaced the hard rectangular keyword highlight with teal typography and used softer mint category capsules. |
| 07 No results | Compared with 01/05's orbit language. Added a restrained mint radial glow and sparkle while retaining recovery controls and the Discover-selected dock. |
| 08 Event full | Compared with 03's teal hero, glass date, crowd silhouette, white sheet and capacity card. Corrected the action-bar expansion, white-sheet continuity and low-contrast disabled action; retained the existing poster and scrollable event details. |
| 09 Registration review | Compared with 02/04's dark-teal card, soft surfaces and row hierarchy. Refined the progress treatment and added a reduced-motion-aware progress fill; retained live profile fields and the server registration flow. |
| 10 Already registered | Compared with 04's selected Tickets dock and 05's mint success disc. Added a highlighted success orbit only for appropriate ticket states and kept used/invalidated wording distinct. |

The [synthetic review gallery](visual-review/target-06-10/index.html) shows five 1170 × 2532 PNGs generated by `tool/target_visual_capture_test.dart` on commit `9d54cac`. These captures are not an installed app and do not include native status-bar chrome, the software keyboard or hosted data. They support visual review, not pixel-perfect or user acceptance. Separately, [Android emulator run 48826533889](https://github.com/MrShabanDev/eventpulse/actions/runs/48826533889) installed the unconfigured app and exercised these target states with fixture data, a fixture router and reduced motion. It is not a visual-fidelity or live-backend test; its screenshot artifact shows the unconfigured setup screen only. Physical-device animation, accessibility, native share/calendar and live Supabase behavior remain unverified.

All six jobs passed on [Actions run 48821429154](https://github.com/MrShabanDev/eventpulse/actions/runs/48821429154) (`d684df8`): Flutter analysis/tests, synthetic captures and QR decoding, PostgreSQL fixtures, isolated PostgREST integration, mocked Edge Functions, and Android debug and **unsigned** release builds. Tests exercise search/recovery actions, full-state and registration routing, account switches, ticket statuses, reduced motion, lifecycle pause, press feedback, ring/progress animation, actual target route transition builders and selected compact-screen/large-text layouts. Sampled target states also pass automated labeled-tap-target and Android 48-logical-pixel guidelines. A widget test is not a physical screen-reader review or device-performance profile.
