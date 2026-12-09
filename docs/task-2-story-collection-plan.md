# Task 2 — Collect real engineer stories: plan

**Goal:** 50 anonymous, consented stories from real engineers by end of January 2027 (minimum 20 before the prototype starts), covering all six life stages.

## Steps

| # | Step | Who | Output | Time |
| --- | --- | --- | --- | --- |
| 1 | Set coverage targets: how many stories per life stage and branch | Claude, Ankit approves | Coverage table (below) | 10 min |
| 2 | Draft the story form: about 8 questions, 5 minutes to fill | Claude | `stories/story-form.md` | 20 min |
| 3 | Write consent and privacy text for the form | Claude | Part of `story-form.md` | 10 min |
| 4 | Build the form in Google Forms (answers go to a Google Sheet) | Ankit, with Claude's guidance | Live form link | 30 min |
| 5 | Test with 2–3 engineer friends and fix confusing questions | Ankit | Final form | 2–3 days |
| 6 | Write share messages: LinkedIn post, WhatsApp message, Reddit post | Claude | `stories/share-messages.md` | 20 min |
| 7 | Share the form and send one reminder a week later | Ankit | Responses coming in | Ongoing, 4–6 weeks |
| 8 | Process each story: anonymise, tag stage, branch and meters, save | Claude, from the Sheet export | `stories/story-NNN.md` files | 10 min per story |
| 9 | Turn 3 sample stories into event cards to test the format | Claude | `stories/sample-events.json` | 1 hour |
| 10 | Weekly coverage check: which stages are short, then a targeted ask | Claude + Ankit | Updated coverage table | 15 min a week |

## Coverage targets

| Life stage | Ages | Target stories |
| --- | --- | --- |
| Campus and first job | 21–24 | 8 |
| Early career | 24–28 | 10 |
| Settling down | 28–33 | 10 |
| Mid-career crossroads | 33–40 | 10 |
| Peak and pressure | 40–50 | 8 |
| Legacy | 50–60 | 4 |

Branch mix: at least 60% Software/IT, the rest Mechanical, Civil and Electrical. At least 10 stories from engineers who moved abroad.

## Rules

- No real names, employers or identifying details are stored in the repo; only anonymised versions.
- The raw Google Sheet stays private with Ankit; it is never committed.
- A story is used only if the person ticked the consent box.
- Contributors can choose a nickname for the credits.
