# Visual reference checklist

The supplied archive contains 80 numbered reference states across eight batches. **Acceptance status: 0 PASS, 0 FAIL, 80 BLOCKED, 0 NOT APPLICABLE.** A BLOCKED entry is not a finding that a screen is broken. No state has an accepted running-app screenshot comparison in the required environment.

Nine selected **synthetic widget-test** captures were manually compared in the [visual sample review](visual-review/index.html); they are useful preliminary evidence, not installed-app/device captures or visual sign-off. The other 71 states have not been captured or compared. Reference boards for every batch are available in the [design canvas](DESIGN_CANVAS.html).

For every BLOCKED row, the next action is to configure a non-production backend and an installed Android app, reproduce the named state using synthetic data, capture the rendered screen at a documented viewport/text scale, compare it with the matching supplied reference, and record evidence and acceptance. Native prompts and scanner states also need compatible device permissions and hardware. An emulator must not be reported as a physical device. PASS or FAIL requires that comparison; NOT APPLICABLE requires a documented scope decision.

A reference state being listed here does not assert that its behavior is implemented or permitted. The SRS governs functionality and permissions; approved-event editing and administrator creation in the references require a stakeholder/security scope decision rather than an automatic NOT APPLICABLE label. Accessibility, supported devices and large text require separate review.

## Batch 1

| # | Supplied reference state | Current comparison |
|---|---|---|
| 01 | Splash | **BLOCKED** — running-app capture and acceptance needed |
| 02 | Discover | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#02-discover) |
| 03 | Event details | **BLOCKED** — running-app capture and acceptance needed |
| 04 | My ticket | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#04-ticket) (different ticket-detail route) |
| 05 | Registration success | **BLOCKED** — running-app capture and acceptance needed |
| 06 | Search | **BLOCKED** — running-app capture and acceptance needed |
| 07 | No results | **BLOCKED** — running-app capture and acceptance needed |
| 08 | Event full | **BLOCKED** — running-app capture and acceptance needed |
| 09 | Registration review | **BLOCKED** — running-app capture and acceptance needed |
| 10 | Already registered | **BLOCKED** — running-app capture and acceptance needed |

## Batch 2

| # | Supplied reference state | Current comparison |
|---|---|---|
| 11 | My registrations | **BLOCKED** — running-app capture and acceptance needed |
| 12 | Category filter | **BLOCKED** — running-app capture and acceptance needed |
| 13 | Ticket cancelled | **BLOCKED** — running-app capture and acceptance needed |
| 14 | Add to calendar | **BLOCKED** — running-app capture and acceptance needed |
| 15 | Share event | **BLOCKED** — running-app capture and acceptance needed |
| 16 | Report event | **BLOCKED** — running-app capture and acceptance needed |
| 17 | Feedback prompt | **BLOCKED** — running-app capture and acceptance needed |
| 18 | Feedback submitted | **BLOCKED** — running-app capture and acceptance needed |
| 19 | Notifications | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#19-notifications) |
| 20 | Notifications empty | **BLOCKED** — running-app capture and acceptance needed |

## Batch 3

| # | Supplied reference state | Current comparison |
|---|---|---|
| 21 | Onboarding discover | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#21-onboarding) |
| 22 | Onboarding register | **BLOCKED** — running-app capture and acceptance needed |
| 23 | Onboarding attend | **BLOCKED** — running-app capture and acceptance needed |
| 24 | Welcome | **BLOCKED** — running-app capture and acceptance needed |
| 25 | Sign in | **BLOCKED** — running-app capture and acceptance needed |
| 26 | Attendee sign up | **BLOCKED** — running-app capture and acceptance needed |
| 27 | Organizer application | **BLOCKED** — running-app capture and acceptance needed |
| 28 | Forgot password | **BLOCKED** — running-app capture and acceptance needed |
| 29 | Reset email sent | **BLOCKED** — running-app capture and acceptance needed |
| 30 | Profile | **BLOCKED** — running-app capture and acceptance needed |

## Batch 4

| # | Supplied reference state | Current comparison |
|---|---|---|
| 31 | Account suspended | **BLOCKED** — running-app capture and acceptance needed |
| 32 | Unauthorized | **BLOCKED** — running-app capture and acceptance needed |
| 33 | No connection | **BLOCKED** — running-app capture and acceptance needed |
| 34 | Edit profile | **BLOCKED** — running-app capture and acceptance needed |
| 35 | Delete account | **BLOCKED** — running-app capture and acceptance needed |
| 36 | Request submitted | **BLOCKED** — running-app capture and acceptance needed |
| 37 | Organizer dashboard | **BLOCKED** — running-app capture and acceptance needed |
| 38 | Create event 1 | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#38-create-event) |
| 39 | Create event 2 | **BLOCKED** — running-app capture and acceptance needed |
| 40 | Create event 3 | **BLOCKED** — running-app capture and acceptance needed |

## Batch 5

| # | Supplied reference state | Current comparison |
|---|---|---|
| 41 | Event manage | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#41-event-manage) |
| 42 | Pending review | **BLOCKED** — running-app capture and acceptance needed |
| 43 | Rejected | **BLOCKED** — running-app capture and acceptance needed |
| 44 | Edit approved event | **BLOCKED** — scope/policy confirmation and, if applicable, running-app capture needed |
| 45 | Request more seats | **BLOCKED** — running-app capture and acceptance needed |
| 46 | Seat request sent | **BLOCKED** — running-app capture and acceptance needed |
| 47 | Cancel confirmation | **BLOCKED** — running-app capture and acceptance needed |
| 48 | Volunteers | **BLOCKED** — running-app capture and acceptance needed |
| 49 | Attendees | **BLOCKED** — running-app capture and acceptance needed |
| 50 | Share poster | **BLOCKED** — running-app capture and acceptance needed |

## Batch 6

| # | Supplied reference state | Current comparison |
|---|---|---|
| 51 | Volunteer assigned | **BLOCKED** — running-app capture and acceptance needed |
| 52 | Volunteer empty | **BLOCKED** — running-app capture and acceptance needed |
| 53 | Camera permission | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#53-camera-permission) |
| 54 | Camera denied | **BLOCKED** — running-app capture and acceptance needed |
| 55 | Scanner | **BLOCKED** — running-app capture and acceptance needed |
| 56 | Valid checkin | **BLOCKED** — running-app capture and acceptance needed |
| 57 | Already checked in | **BLOCKED** — running-app capture and acceptance needed |
| 58 | Invalid or cancelled | **BLOCKED** — running-app capture and acceptance needed |
| 59 | Wrong event | **BLOCKED** — running-app capture and acceptance needed |
| 60 | No connection | **BLOCKED** — running-app capture and acceptance needed |

## Batch 7

| # | Supplied reference state | Current comparison |
|---|---|---|
| 61 | Admin dashboard | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#61-admin-dashboard) |
| 62 | Review queue | **BLOCKED** — running-app capture and acceptance needed |
| 63 | Review detail | **BLOCKED** — running-app capture and acceptance needed |
| 64 | Reject with reason | **BLOCKED** — running-app capture and acceptance needed |
| 65 | Decision recorded | **BLOCKED** — running-app capture and acceptance needed |
| 66 | Users | **BLOCKED** — running-app capture and acceptance needed |
| 67 | User details | **BLOCKED** — running-app capture and acceptance needed |
| 68 | Categories | **BLOCKED** — running-app capture and acceptance needed |
| 69 | Edit category | **BLOCKED** — running-app capture and acceptance needed |
| 70 | Seat requests | **BLOCKED** — running-app capture and acceptance needed |

## Batch 8

| # | Supplied reference state | Current comparison |
|---|---|---|
| 71 | Reported events | **BLOCKED** — [synthetic sample reviewed](visual-review/index.html#71-reported-events) |
| 72 | Report detail | **BLOCKED** — running-app capture and acceptance needed |
| 73 | Platform settings | **BLOCKED** — running-app capture and acceptance needed |
| 74 | Audit log | **BLOCKED** — running-app capture and acceptance needed |
| 75 | Create administrator | **BLOCKED** — protected provisioning scope decision and, if applicable, running-app capture needed |
| 76 | Administrator created | **BLOCKED** — protected provisioning scope decision and, if applicable, running-app capture needed |
| 77 | Loading state | **BLOCKED** — running-app capture and acceptance needed |
| 78 | Error state | **BLOCKED** — running-app capture and acceptance needed |
| 79 | Confirm discard | **BLOCKED** — running-app capture and acceptance needed |
| 80 | Component sheet | **BLOCKED** — running-app capture and acceptance needed |
