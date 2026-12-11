# Screens 06–10: source and implementation map

## Source boundaries

- **Content and intended interactions:** only figures 06–10 in the attached `EventPulse_Batch1.html` (SHA-256 `a3e6eae7404209da209e614a9785bb3c67d2954b6881a347c1724cd6befae8e9`). The attachment is a static design document with no JavaScript; buttons and other interactions must be connected to the existing Flutter application rather than treated as working HTML functionality. Figures 01–05 from this attachment are excluded.
- **Visual and motion reference:** only the Google Drive Batch 1 `01_splash.png` through `05_registration_success.png`, its corresponding Batch 1 HTML, motion video and tokens JSON. Screens 01–05 are reference material and are not redesign targets.
- The references use DM Sans; Abyss `#012F34`, Deep Teal `#024A4B`, Teal `#067269`, Emerald `#06BD9B`, Aqua Mint `#49E3C7`, Mint `#7AF8C5`, Pale Mint `#9CFBDF`, Mist `#F2FCFA` and White `#FFFFFF`. The five-screen motion video is 7.96 seconds at 25 fps. The token file specifies staggered entrances, card movement, ring draws, 150 ms press feedback, a 12-second orbit loop and reduced-motion alternatives.
- Preserve the existing Supabase-backed event, registration and ticket operations. Sample names, events and counts in the attachment are illustrative, not production data. The existing shared `EPBottomNav` remains the only bottom-navigation component.

## Target mapping

| ID | Original purpose and content | Flutter target and data | Motion direction from Drive 01–05 | Status / evidence |
|---|---|---|---|---|
| 06 | Search; query, result count, category chips, event cards and main dock | Search route; existing approved-event search and category providers; cards open real event details | Search and results enter in a short stagger; selected chips and cards respond to interaction | Implementation written; CI and visual comparison pending |
| 07 | No results; query, empty message, suggested categories, Browse all events, Clear search and main dock | Empty state of the search route; reset query/category or select a real category | Soft orbit/sparkle illustration, staged message and actions | Implementation written; CI and visual comparison pending |
| 08 | Event full; event date, title, capacity, explanatory notice, organizer, free entry and disabled registration | Full-event variant of event details; current event data and capacity, with share/back retained | Dark hero, glass date, entrance and availability-ring draw | Implementation written; CI and visual comparison pending |
| 09 | Review registration; event summary, full name, email, phone, university, department, free-entry notice, confirm and back | Existing registration route; current profile and event; existing transactional registration RPC | Staged header, event card, profile rows and actions; press feedback | Implementation written; CI and visual comparison pending |
| 10 | Already registered; explanation, event summary, registration state, View my ticket, Back to event and main dock | Existing registration route's already-registered state; existing user's ticket and event | Success-style orbit/check, staged summary and actions | Implementation written; CI and visual comparison pending |

The app must not claim a ticket is usable if its server status is used or invalidated. Email confirmation depends on the deployed notification configuration, so the UI must not promise delivery unconditionally. Device behavior, real backend integration, full-resolution renders and visual acceptance must be reported separately from synthetic widget tests.

## Review and limitations

The implementation uses a shared 12-second lifecycle-aware orbit, staggered finite entrances, animated selections and press feedback, a capacity-ring draw, and reduced-motion final states. The search field on Discover opens the new search route without changing Discover's visual design; the registration action now reaches the already-registered state when a current ticket exists. Ticket lookup is scoped to the signed-in user. Registration and capacity are still enforced by the existing RPC, not by animation or UI state. The search filter quotes reserved PostgREST syntax; it still requires hosted integration testing.

Automated tests and synthetic captures have been added but are **not yet confirmed passing**. A passing widget capture cannot establish pixel-perfect fidelity, physical-device behavior, native status-bar appearance or a live backend.
