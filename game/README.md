# COMMIT — Godot project (prototype v0.9, tested on Godot 4.7.2)

Playable prototype: Campus + Early Career stages (age 21–28): 15 decisions, 1 merge conflict, 3 delayed consequences.

**v0.3 look:** cartoon characters (you, family, colleagues) who react to your choices with their faces; one speech bubble at a time; 2–3 big choice cards with plain-English actions and coloured effect chips; advice and put-off as small buttons; pick your look at the start.

**v0.2 look:** illustrated scenes (placeholder art), a home hub, decisions on your phone, laptop or in person, plain-English command cards with a `?` that explains the real git command, a merge-conflict screen, a year recap that asks you to push, and clone and ending screens. Screenshots: `docs/images/v0.3/`.

## New in v0.9: sounds, music jingles and a Windows build

- Every button clicks; checkboxes toggle with a sound; short CC0 music jingles play on the title, when you commit your 5-year plan, at the end of a week in Pune, when you finish Level 1 and when you die. Sounds come from Kenney's Interface Sounds and Music Jingles (via the mirror at github.com/ETdoFresh/kenney.nl); see `assets/CREDITS.md`. `scripts/sfx.gd` is autoloaded as `Sfx`.
- **Windows build:** `export_presets.cfg` has a "Windows Desktop" preset that makes a single `COMMIT.exe`. Export with the Godot 4.7.2 export templates installed: `godot --headless --path game --export-release "Windows Desktop" ../build/COMMIT.exe`. The `build/` folder is not committed.

## v0.8: life planning at 21

After the starting-point summary, two new screens come before the game starts:

- **Career guide (`life.config`):** the jobs your degree and branch lead to (6 paths for CS/IT, 3 each for Mechanical, Civil, Electrical and ECE), with what the work is, skills to build, fresher pay and a 5-year estimate in lakhs per year. Pick a path and set your target package at 26 (`life.milestone`).
- **5-year planning call (`life.review`):** a video call with Mrs. Rao. It shows your package, income tax under the FY 2026-27 new regime, provident fund and take-home pay; you set monthly expenses and pick goals (emergency fund, bike or car, parents' health fund, wedding, home down payment, course fund) with amounts and years, and an investing style (safe, balanced, growth). It works out the monthly SIP each goal needs and tells you if you can afford it. NRIs see their pay converted to rupees and the NRE, NRO and FCNR accounts explained.
- `life.commit` saves the plan; an affordable plan gives a little Peace and Money at the start.
- All figures live in `data/finance_india.json` with sources and the date researched (December 2026): PPF 7.1%, EPF 8.25%, SBI FD 6.25%, Nifty 50 about 11–12% over 20 years, tax slabs, fresher pay ranges, exchange rates. Update this file before each release.
- Screenshots: `docs/images/v0.8/`. Test: `--shot=career:1:/tmp/c.png`, `--shot=plan:2:/tmp/p.png` (2 = NRI preset).

## v0.7: daily life in Pune

Title screen → **Live a week in Pune (daily life)**, then the counsellor or a quick-start character.

- **City map:** a stylised map of Pune with its real neighbourhoods (Hinjewadi, Wakad, Baner, Aundh, Kothrud, Shivajinagar, Deccan, the old city, Koregaon Park, Viman Nagar, Lohegaon) and 11 places: your PG, the office, a park, a gym, a cricket ground, FC Road, the old city temple and Shaniwar Wada, restaurants, a mall, the railway station and the airport (locked until you go abroad).
- **Daily life:** weekdays have a morning and an evening around work; weekends have three slots. Tap a place, pick how to get there (walk, bike, bus or metro, cab, each with a real ₹ cost) and what to do: yoga, a run, the gym, cricket, street food, dinner out, a movie, the temple, cooking, calling home, a course, a side project, visiting your parents.
- **Life gets in the way:** friends message you with invites (say no too often and they stop asking); some evenings work asks you to stay late, or you can `life.push` your code and hand over.
- **Week summary:** meter changes, money spent as a share of a week's pay, and habits. Do something healthy 3 times and you can `life.add` it, then `life.commit` your routine; keep it up for a streak bonus, or let autopilot play a week from your routine.
- **First visit downloads the city:** a `life.fetch pune` screen the first time (remembered after that). City data: `data/cities/pune.json`; activities: `data/activities.json`.
- Test: `godot --path game res://scenes/city.tscn -- --autorun` (plays two weeks); screenshots with `--autorun --shot=map|summary|fetch:/tmp/x.png`.

## v0.6

- **Real art:** Kenney CC0 characters (your look picks one of 4), tiles, items and enemies; a pixel city skyline by ansimuz with parallax. Credits: `assets/CREDITS.md`.
- **Sound and juice:** effects for jump, pickups, hits, flags, decisions, clone and the level end; particle bursts, landing dust, screen shake, squash and stretch.
- **Speech bubbles in the world:** walk up to someone and their bubble shows what they want; press E and their full message appears above them, with numbered choices beside you (1–9 to choose, Esc to walk away).
- **Career counsellor setup:** "Talk to the counsellor" sits you down with Mrs. Rao in her office. She asks 18 short questions one at a time (home, studies, work, pay, savings, loans, spending, insurance, family, parents, wellbeing, goals), reacts to each answer with real advice, and your file fills up on her desk. Questions that don't apply are skipped. Beats are in `data/profile_fields.json` → `beats`.
- Screenshots: `docs/images/v0.6/`.

## Player setup (v0.5)

After the title screen: pick a look and name, then either a **quick-start character** (Fresher from Pune, Mid-career in Bengaluru, NRI engineer abroad), **Make it me** (5 optional steps covering 51 factors: home, where you live now, education, work, earnings, savings, loans, spending, insurance, family, lifestyle, goals, risk), or **Just play**. A summary shows your starting meters and the reason for each. Answers set starting meters and flags that unlock profile events (work-pass renewal for NRIs, school meeting for parents, parents' medical bills). Everyone starts at 21 for now. Field definitions: `data/profile_fields.json`; presets: `data/presets.json`.

## Adventure mode (v0.4)

The title screen now starts **Play the adventure**: a side-scrolling level where you run and jump with your cartoon character.

- **Controls:** ← → (or A/D) to move, Space (or W/↑) to jump, E to talk.
- **Level 1, Campus to first job (age 21–22):** campus → Pune → tech park; 6 people to talk to (each a life decision), 29 pickups (coins = Money, books = Career, hearts = Health, houses = Family, lotus = Peace) and 5 bugs (jump on them to fix them; touching them hurts).
- **Checkpoint flags = `life.push`:** touching a flag saves your progress. The middle flag is your 22nd birthday.
- **Falling into a gap or losing all health = death:** `life.clone` brings you back at the last flag; decisions you didn't push are lost and those people talk to you again.
- **Story mode (cards only)** is still on the title screen.
- Test: `godot --headless --path game res://scenes/level.tscn -- --autorun`

## Run it

1. Install **Godot 4.7.2** (standard version, not .NET) from godotengine.org.
2. Download this repo (GitHub → Code → Download ZIP) and unzip it.
3. Open Godot → **Import** → select `game/project.godot` → **Import & Edit**.
4. Press **F5** (or the ▶ Run button).

## What's in it

| Path | Purpose |
| --- | --- |
| `scripts/game_state.gd` | Meters, flags, commits, push snapshots, stash, clones |
| `scripts/event_manager.gd` | Loads events and picks the next one (delayed → stashed → regular) |
| `scripts/main.gd` | All screens: title, profile, hub, decision, merge, recap, death/clone, ending, life.log drawer |
| `scripts/city.gd` | Daily life: city map, places, travel, activities, invites, week summary, habits |
| `scripts/level.gd` | Adventure mode: Level 1 world, player, pickups, bugs, people, flags, decisions, clone |
| `scripts/character.gd` | Draws the cartoon characters and their moods (placeholder art) |
| `scripts/scene_view.gd` | Draws the placeholder scenes (room, office, campus, parents' home, counsellor's office) |
| `assets/` | Kenney CC0 art and sounds, ansimuz city background, licences |
| `data/events.json` | All story content; add events here without touching code |

## Rules implemented

- 2 events per year; yearly drift (salary, stress, skills going stale).
- `life.branch` previews effects as arrows; `life.commit` (and custom commands such as `life.hotfix`) decides.
- `life.stash` postpones: the event returns next year; stashing it again logs a regret.
- `life.pull` / `life.fetch` show advice without spending a turn.
- `life.push` saves a snapshot. Health 0 = death → `life.clone` restores the last push (3 clones), unpushed decisions are lost.
- Other meters at 0 trigger a crisis and reset to 10.

## Testing without clicking

```bash
godot --headless --path game -- --autoplay            # plays a full life, prints the log
godot --headless --path game -- --autoplay --fragile  # low health: tests death and life.clone
godot --path game -- --autoplay --shot=merge:1:/tmp/merge.png  # screenshot a screen (hub, decision, merge, recap, death, ending)
godot --path game -- --autoplay --counsel             # answers all counsellor questions, prints her reactions
godot --path game -- --shot=setup_form:8:/tmp/q8.png  # screenshot counsellor question 8
godot --path game res://scenes/level.tscn -- --shot=dialog:/tmp/d.png  # adventure screenshots: teaser, dialog, death, goal or an x position
```
