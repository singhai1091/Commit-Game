# COMMIT: An Engineer's Life — Game Design Document

Dec 9, 2026 · Ankit Singhai · Draft v0.6

Live, editable version: https://claude.ai/artifact/Fj9s9DhnhZviXKtZWQYeRW

## Overview

**COMMIT** is a narrative life-simulation game: the player lives one engineer's life from campus placement to retirement through about 40 hard choices, and every choice costs something.

**One-line pitch:** *Every engineer commits code. This game asks what you commit your life to.*

| Item | Decision |
| --- | --- |
| Working title | COMMIT: An Engineer's Life (the word means both a code commit and a life commitment) |
| Genre | Narrative choice game / life simulation (in the family of *Reigns*, *Papers, Please*, *Spent*) |
| Session length | 45–90 minutes per full life; replayable for different paths and endings |
| Target audience | Engineers aged 22–45, their families, students choosing engineering, especially in India and the Indian diaspora |
| Platforms | PC first (Windows, Mac, Linux via itch.io and Steam), then Android; iOS later |
| Engine | Godot 4 (free, exports to all target platforms) |
| Price model | Free demo chapter + paid full game (see Business model) |

**Vision:** a player should finish a run and say *"that was my life"* or *"that was my father's life"*, then share their ending summary.

## Game objectives

Seven objectives decide every design choice; a feature that serves none of them waits for a later version.

| # | Objective | How the game meets it |
| --- | --- | --- |
| 1 | Interactive, with a real game UI | Illustrated scenes, phone, laptop and chat screens, animations and sound; never a plain list of text |
| 2 | Fun that mirrors day-to-day work | Your work depends on other teams (QA, DevOps, Product, another player); waiting, chasing, helping and being blocked are part of play |
| 3 | Easy: just pick a command | Every action is one tap on a command card; no typing, nothing to memorise |
| 4 | Playable without knowing git | Each command shows a plain-English action first; an "In real git" card teaches the real concept, so BAs and product owners learn git as they play |
| 5 | Clear screen flow | One home hub, every screen within two taps of it, a visible way back, no dead ends |
| 6 | Help young engineers plan their life | A career guide at 21, 5-year goal calls, a Money app that shows how much to invest and where, and NRI accounts when you move abroad |
| 7 | Simple and friendly to look at | Cartoon characters who react with their faces, one speech bubble at a time, 2–3 big choice cards |

## Design pillars and the real-people connection

The game connects to real people by being built from real engineers' stories and by ending with a life summary players recognise as their own.

**Five design pillars**

1. **No right answers.** Every option gains something and costs something. If one choice is obviously best, it gets rewritten.
2. **True to life.** Details come from real engineers: the midnight production call, the EMI, the visa renewal, the parent's hospital bill. Specific beats dramatic.
3. **Time is the real currency.** Money can be earned back; missed birthdays cannot. The game makes that visible.
4. **Consequences arrive late.** Many choices pay off or hurt years later, the way real life does.
5. **Reflection over winning.** There is no game-over screen for a "bad" life, only an honest summary of the life lived.

**How it connects to real people**

- **Built from real stories:** at least 30% of events are adapted from anonymous stories submitted by real engineers, credited in-game as "Based on a true story".
- **"Was this you?" button:** after each true-story event, players can tap *This happened to me too*; the game shows how many others chose the same.
- **Choice statistics:** after each decision, an optional screen shows what percentage of players chose each option.
- **Shareable life summary:** the ending is a one-page card (career, family, health, regrets) designed to screenshot and share.
- **Story submission:** an in-game link lets players submit their own story for future updates, so the community grows the game.
- **Couples mode (version 1):** a partner plays the same life from their side; shared decisions become pull requests both must agree on (see Multiplayer).

## Core mechanic: life commands

The player's life is a repository, and every decision is made by choosing a git-style **life command** from a `life --help` menu; there is no terminal to type into, but every choice reads and feels like running a command.

**How a decision screen looks**

```text
$ life --help                                      Age 29 · 2034

[Recruiter] Onsite in Singapore, 6 months, double salary.
Your wife is 7 months pregnant.

usage: life <command>

  life.branch   "Take the onsite"        preview what would happen
  life.commit   "Stay for the baby"      decide
  life.stash    "Decide next month"      postpone (adds to the regret pile)
  life.pull     "Ask Meera for advice"   learn more before deciding
  life.rebase                            fatal: life has no rebase

Money ▓▓▓▓░  Career ▓▓▓▓▓  Family ▓▓▓░░  Health ▓▓▓▓░  Peace ▓▓▓░░
```

**Rules of the menu**

- Each option shows the command, the choice in plain words, and a one-line description, the way `git --help` does.
- Only the commands that fit the moment appear; `life.status` and `life.log` are always available.
- The player clicks or taps an option (keyboard shortcuts on PC); the game then shows the command as "run", e.g. `$ life.commit -m "stay for the baby"`.
- `life.rebase` always appears, greyed out, with the message *fatal: life has no rebase* — the game's way of saying you can only move forward.

**Command set**

| Command | What it does in the game |
| --- | --- |
| `life.status` | Shows the five meters, open decisions and stashed items |
| `life.branch` | Previews an option: shows its likely effects before you decide |
| `life.commit` | Makes the decision; the commit message is pre-filled and the player can edit it |
| `life.push` | Makes a decision public and final (tells manager, partner, parents); unpushed commits can still be changed |
| `life.stash` | Postpones a decision; stashed decisions return later, often as regrets |
| `life.revert` | Undoes a past decision, with a cost (quitting a new job, moving back home) |
| `life.merge` | Joins two lives or plans: marriage, a partner's career, parents moving in |
| Merge conflict | Career and family collide; the player resolves each conflicting part by keeping one side |
| `life.pull` | Learns from a mentor, a course or a friend before deciding |
| `life.fork` | Starts your own company |
| `life.log` | Your life history; it becomes the ending summary |
| `life.clone` | Brings you back after your character dies (see below) |

**Command naming rules**

1. **Real git name first:** if a git command's meaning fits the life action, use its exact name (`commit`, `push`, `stash`, `blame`).
2. **Flags for variations:** use git-style flags instead of new commands (`life.reset --soft` vs `life.reset --hard`, `life.commit -m`).
3. **New commands only when git has none:** a new command is one lowercase verb that sounds like git (`life.sleep`, `life.hotfix`), marked *custom* in the help menu.
4. **Every command has a one-line `--help` description**, written in plain words a non-engineer understands.
5. **Unlock gradually:** the core commands appear in the tutorial; others unlock at the life stage where they first matter, so the menu never feels crowded.

**Extended commands** (unlock during the game)

| Command | Based on | What it does in the game | Unlocks at |
| --- | --- | --- | --- |
| `life.init` | git init | Starts a new life: the opening screen | Start |
| `life.config` | git config | Sets name, gender, hometown and engineering branch | Start |
| `life.add` | git add | Takes on something new: a loan, a pet, a responsibility | Campus |
| `life.fetch` | git fetch | Gathers information without acting: ask around, research an offer | Campus |
| `life.diff` | git diff | Compares your life now with an earlier year, or with a friend's | Early career |
| `life.tag` | git tag | Marks a milestone (wedding, promotion, first child) in `life.log` | Early career |
| `life.remote` | git remote | Keeps a long-distance link alive: parents back home, partner in another city | Settling down |
| `life.reset --soft` | git reset | Takes a sabbatical: Career pauses, Health and Peace recover | Mid-career |
| `life.reset --hard` | git reset | Starts over after burnout: big Career loss, Health restored | Mid-career |
| `life.restore` | git restore | Repairs a damaged relationship; takes several years of effort | Mid-career |
| `life.cherry-pick` | git cherry-pick | Adopts one habit or value from a mentor or friend | Mid-career |
| `life.blame` | git blame | Shows which decisions shaped each meter | Peak |
| `life.bisect` | git bisect | Finds the decision where a meter started falling | Peak |
| `life.gc` | git gc | Lets go of old stashed regrets; costs time, raises Peace | Legacy |
| `life.sleep` | custom | Rests: Health up, one turn spent | Campus |
| `life.call` | custom | Calls family: Family up, small time cost | Campus |
| `life.hotfix` | custom | Fixes a 2 a.m. production or site emergency (work mini-task) | Early career |
| `life.deploy` | custom | Ships a big work project; result affects Career | Early career |
| `life.retire` | custom | Ends your career and moves to the Legacy stage early | Legacy |

**`life.clone`: coming back to life**

- If Health reaches 0 and the character dies, or a crisis ends the life early, the screen shows `fatal: process life terminated` and offers `life.clone`.
- Cloning restores the player from their **last pushed commit**; anything committed but not pushed since then is lost, so pushing often matters.
- Each life allows **3 clones**. Every clone leaves a mark: a scar line in `life.log` and in the ending summary (e.g. "Cloned twice: heart attack at 44, burnout at 51").
- With no clones left, the life ends there and goes straight to the ending summary.
- At age 60 a final `life.clone` passes your repository to your child: a New Game+ that starts with your values and your regrets.

**First day at work = tutorial:** in the first job, a senior engineer walks the player through `life.status`, `life.branch`, `life.commit` and `life.push` on small decisions, so the commands are learned inside the story.

## Commands for people who don't know git

Every command card leads with a plain-English action, so a business analyst or product owner can play without knowing git and learns it along the way.

**Each card has three layers**

1. A big plain-English action: "Decide", "Preview", "Put off", "Tell everyone".
2. The command in small type underneath: `life.commit`.
3. An "In real git" card on tap: one sentence on what the command does for real software teams.

| Command | Card says | In real git (taught in the game) |
| --- | --- | --- |
| `life.commit` | Decide | Saves a change, with a message describing it |
| `life.push` | Tell everyone (saves progress) | Sends your saved changes to the shared repository so the team can see them |
| `life.branch` | Preview a path | A separate line of work where you try something without touching the main version |
| `life.merge` | Combine | Joins two lines of work into one |
| Merge conflict | Clash | Two people changed the same thing; a person must choose what to keep |
| Pull request | Ask for approval | Asks teammates to review and approve a change before it joins the main version |
| `life.stash` | Put off | Parks unfinished changes for later |
| `life.pull` | Ask for advice / catch up | Brings in the latest changes from others |
| `life.revert` | Undo, at a cost | Adds a new change that reverses an old one |
| `life.clone` | Come back | Makes a full copy of a repository |
| `life.log` | Your story so far | The history of every change |

**Git badge:** the game tracks the concepts a player has met; the ending card says "You now know the 12 git ideas software teams use every day."

## Team dependencies: work like a real project

Office goals need other teams to deliver, just as in real projects, so the player must wait, chase, help or work around them.

- **Projects:** each work project lasts 1–2 in-game years and has tasks owned by You, QA, DevOps, Product Owner, Design, or another team's API.
- **Dependency board:** a simple board on the office laptop with four columns: To do, Blocked, In review, Done.
- **Blocked tasks:** the player can wait, chase for status (`life.fetch`), help the other team (costs Health and time, builds Network), or work around it (risk of a later outage).
- **Pull requests:** finished work needs a reviewer's approval; how fast you get one depends on your Network.
- **Who the other teams are:** characters in single-player; real players in Couples mode and, later, Office mode.

**Example:** go-live needs DevOps to open firewall ports, and DevOps is short-staffed. Escalate (Career ↑, Network ↓), help them over the weekend (Health ↓, Network ↑), or go live without it (risk of a 2 a.m. outage).

## Multiplayer

Version 1 ships single-player plus two multiplayer modes: Compare lives and Couples mode; Office mode follows later.

**Compare lives (play alone, share together)**

- Share your `life.log` and ending card by link or image.
- `life.diff @friend` shows two lives side by side: where you chose differently and how each turned out.
- Weekly same-seed challenge: everyone lives the same events; the leaderboard ranks balance, not money.
- Choice statistics after each decision: what percentage of players chose each option.

**Couples mode (2 players)**

- Player 1 is the engineer; Player 2 is the partner, with their own career, meters and family.
- Big shared decisions become **pull requests**: one player opens one ("Take the Singapore onsite"); the other approves, requests changes or rejects.
- **Merge conflicts are negotiated:** each player picks for their own side, and the merge completes only when both agree.
- Each player has their own phone screen, so some messages stay private.
- Play on one device taking turns first, then online with an invite code.
- The ending is a joint summary of both lives.

**Office mode (later, 3–5 players):** everyone is an engineer on the same release, and team dependencies are between real players.

**Technical notes**

- Compare lives needs a small backend for share links, choice statistics and the weekly seed.
- Couples online uses Godot's built-in multiplayer with a hosted relay; because play is turn-based, a player can take a turn and come back later, which keeps server costs low.
- Guest play by default; optional sign-in keeps history across devices.
- Couples mode adds about two months to the plan.

## Screen flow

The home hub is the centre of the game: every screen is at most two taps from it, and every screen has a back button in the same place.

![Screen flow: 10 screens, 1 hub](images/screen-flow.png)

Notifications (a phone buzz, a blocked task) take the player straight to the screen that needs them; the year recap always returns to the hub.

## Life planning and money

The game helps a 21-year-old engineer understand the choices ahead before making them: which jobs their degree leads to, what pay to aim for, how to set 5-year goals, how much to invest and where, and what changes when they move abroad.

**How it plays**

1. **Age 21, career guide (`life.config`):** pick your degree and branch; see the job paths it opens, the skills each needs, and typical starting pay; choose a target package, which becomes your first milestone.
2. **5-year planning call (`life.review`):** at 21, 26, 31 and every 5 years, a mentor call sets goals such as an emergency fund, a home down payment, children's education, parents' care or a return to India; the game shows the monthly investment each goal needs.
3. **Money app on your phone:** each month salary splits into expenses, EMIs, investments and family support; big decisions (a car on EMI, sending a bonus home, an onsite offer) change it immediately.
4. **Plan versus reality (`life.diff plan..now`):** each review shows where you are ahead or behind, and you adjust.
5. **Abroad (NRI):** `life.remote add` opens NRE, NRO and FCNR accounts, `life.push india` sends money home, and `life.checkout india` plans a return, with what changes in tax and accounts.

**Git mapping**

| Real-life planning | Life command |
| --- | --- |
| Degree and branch decide job options | `life.config` |
| Target package and 5-year goals | `life.milestone` (custom) |
| The 5-year planning call | `life.review` (custom) |
| Plan versus actual | `life.diff plan..now` |
| Monthly investing (SIP, EPF, PPF, FD) | `life.add` |
| Emergency fund | `life.stash` |
| Trying an investment mix before committing | `life.branch` |
| Combining finances with a partner | `life.merge` |
| NRI accounts (NRE, NRO, FCNR) | `life.remote add` |
| Sending money home | `life.push india` |
| Moving back to India | `life.checkout india` |
| Money history and compounding | `life.log --money` |

**Built so far (prototype v0.8)**

- Steps 1 and 2 above are playable: the career guide (`life.config`, `life.milestone`) and the first 5-year planning call (`life.review`), right after setup.
- The numbers come from a researched data file dated December 2026: PPF 7.1%, EPF 8.25%, a big-bank FD about 6.25%, the Nifty 50 about 11–12% a year over 20 years, FY 2026-27 new-regime tax slabs, fresher pay by branch and company type, and approximate exchange rates.
- **v2.4-preview (3D city):** steps 3 and 4 are now playable.
  - The Money app opens on your phone (M key, or the Bank ATM). It shows a salary slip with EPF and income tax, the monthly bills you can change with − / + (`life.add`, `life.push india`, `life.stash`), the investment mix (`life.branch`), goals with progress bars (`life.diff plan..now`), and a net-worth history (`life.log --money`).
  - Each Saturday is a month end. A money review with Mentor Rao every 3 months (`life.review`) compares the plan with reality.
  - Choices you made earlier change your monthly bills (EMIs, rent rises, classes).
- **v2.5-preview:** step 5 (NRI) is now playable.
  - You can accept a transfer to Singapore, Dubai, Germany, the UK or the US (`life.checkout <country>`).
  - Each country has its own salary slip with local tax and pension (`data/abroad.json`, researched December 2026).
  - You can open NRE and NRO accounts and move money into an FCNR deposit (`life.remote add`), and send money home (`life.push india`, `life.push nre`). The rupee exchange rate moves over time.
  - You can move back to India as RNOR (`life.checkout india`).
- Still to build: city maps for the foreign cities (the 3D city stays Pune for now), Singapore PR and CPF, and couples' finances (`life.merge`).

**Rules for money content**

- Salary ranges, interest rates, tax and NRI rules change every year; they live in a data file that is researched and updated before each release, never hard-coded.
- Every money screen says the numbers are illustrative and the game is not financial advice.

## Questions in the world

Instead of a long form before the game, the big setup questions are asked by people in the city as you walk around. Each answer is saved to your profile, changes your meters straight away, and opens or closes later events. Story mode keeps the full form for players who prefer it.

| Who asks | Where | What it decides |
| --- | --- | --- |
| Mr. Deshmukh, PG owner | At your PG | Shared room, single room or a flat near the office: rent, money, peace |
| Ms. Kapoor, HR | At TechNova IT Park | Degree and branch, then the job offer: services, product or business analyst track |
| Papa | Phone call while you walk | Money sent home, parents depending on you, their health insurance |
| Rohan | Chai stall | Master's, MBA or keep working |
| Bank kiosk | Near the chai stall | SIP, savings, a phone on EMI, health insurance |
| Meera | Office or restaurant | Single, relationship, or parents looking for a match |
| Mrs. Rao | Outside Spice Route | Your 5-year goal: promotion, a home, going abroad, or staying close to family |

- A "!" floats over anyone with a question for you, and a "Today" list shows what's pending.
- Some questions wait for others: the job offer comes after you tell HR what you studied.
- The questions live in a data file (`data/encounters.json`), so new ones can be added without code.

## What makes it fun

- **Mini-games at places:** football at the box turf (built), cricket nets, office bug squash, a chai-stall rush, cooking.
- **Friends who remember you:** friendship hearts, invites, and lines that refer back to what you did.
- **Surprises:** monsoon rain, Ganpati procession, a stray dog to adopt, the boss calling at night, traffic jams.
- **Unlock and collect:** Pune stamps for every place, achievements, a bike then a car, a better room or flat.
- **Your answers come back:** the choices you made in the questions above return as consequences weeks later.

## Daily life

Big decisions are only part of an engineer's life. Most of it is ordinary days: the commute, chai with the team, a cricket match on Sunday, yoga before work, a dinner that costs too much. In COMMIT the player lives these days between the big decisions. Each small choice moves the meters a little, and over months the small choices add up to the big ones.

**How a day works**

- A weekday has two free slots, **morning** (before work) and **evening** (after work). A weekend day has three: morning, afternoon and evening.
- Work fills the middle of the weekday on its own. Deadlines, on-call weeks and late calls with onsite teams can take your evening slot, so team dependencies reach into your personal life.
- To use a slot, the player walks or travels to a place on the city map and picks an activity there.
- A week takes about two to three minutes to play. A player who doesn't want to plan every day can turn on **autopilot**, which repeats their saved routine until something new happens.

**Activities (first set)**

| Activity | Where | When | Cost | Effect |
| --- | --- | --- | --- | --- |
| Yoga or a morning run | Park, home | Morning | Free | Health up, Peace up |
| Gym | Gym | Morning or evening | Monthly fee | Health up a lot |
| Cricket, football or badminton with friends | Ground, court | Weekend | Small | Health up, Peace up, Network up |
| Dinner out or street food with friends | Restaurants, food streets | Evening | Money down | Peace up, Network up |
| Cook at home | Home | Evening | Groceries | Money saved, Health up |
| Call home | Anywhere | Evening | Free | Family up |
| Visit parents | Bus, train or flight home | Weekend | Travel cost | Family up a lot, tiring |
| Online course or certification | Home, café | Any | Course fee | Career up, Peace down if overdone |
| Team lunch or office party | Office, restaurant | Weekday, Friday evening | Small | Network up, Career up |
| Movie or mall | Mall | Evening, weekend | Money down | Peace up |
| Temple, prayer or meditation | Temple, home | Any | Free | Peace up |
| Side project | Home, café | Any | Free | Career up, Health down if overdone |
| Sleep in | Home | Morning | Free | Health up |
| Time with partner (if engaged or married) | Anywhere | Evening, weekend | Varies | Family up, Peace up |

**Rules**

- Prices follow the city and the player's money: a dinner in Pune, Bengaluru, Singapore or London costs what it would really cost there, in that currency.
- **Habits:** doing the same healthy activity three or more times a week builds a streak with a small bonus; skipping breaks it. `life.add` puts a habit into your routine (staged) and `life.commit` saves the week's routine, so the player practises the real git staging idea on something they already understand.
- **Friends invite you:** people you meet (Rohan, colleagues, neighbours) ask you out. Saying no too often lowers Network and Peace; saying yes too often costs money and sleep.
- **Variety wins:** repeating one fun activity gives less each time. The healthiest weeks mix body, people, family and rest.
- **Daily life feeds the story:** months without exercise can trigger a health scare; regular team lunches can bring a job referral; skipping calls home makes Papa's messages sound sadder. Small choices become the reasons behind big events.
- No tracking pressure: the game never shames the player. A bad week simply shows its cost and the next week starts fresh.

## City maps

Every city the player lives in is a map they can see and move around, so they always know where they are and where they're going.

**What the map shows**

- A friendly cartoon map seen from above, based on the real city's layout and its real neighbourhoods and landmarks, but simplified and hand-drawn. It is not a street map.
- Places the player can go: home (PG, shared flat or own flat), the office or IT park, restaurants and food streets, parks, a gym, a mall, a temple, the railway station and the airport.
- Markers for **you are here**, **home** and **work**, and the week's route drawn as a light trail.
- The first city, **Pune**, uses real neighbourhood names: Hinjewadi (IT park), Baner and Wakad (flats and PGs), Kothrud, Shivajinagar, FC Road (food and college crowd), Koregaon Park (restaurants), Viman Nagar and the airport, and Shaniwar Wada as a landmark.

**Travel**

- Moving between places takes time and money. The player chooses bike, bus, metro, auto or cab, each with a different cost, time and stress.
- Where you rent decides your commute: a cheap PG far from Hinjewadi saves money but eats evening slots and Peace. This makes "where should I live?" a real choice.
- Each city brings its own life: Ganpati festival in Pune, traffic in Bengaluru, monsoon flooding, Singapore's hawker centres, winter in Germany.

**Cities in version 1**

- India: Pune, Bengaluru, Hyderabad and the player's home town (a tier-2 city such as Indore).
- Abroad: Singapore, Dubai, Germany, London and the US Bay Area, unlocked through onsite or job decisions (`life.remote`).
- Each city has its own data file: currency, rent, salaries, food and travel prices, weather, festivals and, for cities abroad, visa rules.

**Downloading cities**

- The game ships with the home town and Pune. Other cities are downloaded the first time the story takes you there, so the first install stays small (especially on phones). The loading screen shows `life.fetch bengaluru`, which is what `fetch` means in real git: download what the remote has.
- Once downloaded, a city works offline. The PC (Steam) version can include all cities in the install.
- A city pack holds the map art, places, prices and city events. New cities can be added after release without updating the game itself.

**Map data**

- The maps are drawn by an artist using real maps only as a reference for layout and names. If we ever show real street data, OpenStreetMap allows it but requires the credit "© OpenStreetMap contributors" and following its licence (ODbL).
- Places on the map are general (a food street, a park); the game doesn't name or advertise real businesses.

## Player character, setting and cast

The player is an Indian engineer whose career starts in India and may move abroad; the player chooses the name, gender and engineering branch at the start.

**Player character**

- **Customisable:** name, gender, hometown (metro or small town), and branch: Software/IT, Mechanical, Civil, or Electrical.
- **Background roll:** family finances (tight, middle, comfortable) and one family expectation ("Get a government job", "Go abroad", "Be a doctor" that you didn't become). These shape early events.
- **Branch changes flavour, not structure:** a civil engineer faces site-safety dilemmas where a software engineer faces production outages; the same life stages and stats apply.

**Setting**

- Starts in an Indian city (Pune, Bengaluru, Hyderabad, Chennai or a tier-2 town).
- Possible moves: another Indian city, the Gulf, Singapore, Europe, or the US, each with its own events (visa renewals, loneliness, cost of living, kids' schooling, the "return to India?" question).
- Time span: age 21 to 60, about 1990s-born generation, set in a lightly fictionalised present so no real company or person is named.

**Supporting cast** (fictional, recurring)

| Character | Role | What they pull you toward |
| --- | --- | --- |
| Amma / Papa | Parents | Stability, staying close, marriage, their health needs |
| Partner | Spouse (met or arranged) | Shared time, their own career, where to live |
| Kids (1–2) | Children | Presence, school fees, "you're always on your laptop" |
| Rohan | College best friend | Startup offers, risk, honest advice |
| Meera | First manager / mentor | Growth, ethics, loyalty |
| Vikram | Rival colleague | Competition, office politics |
| The Recruiter | Recurring caller | Better pay, relocation, contract roles |
| The Body | Your own health, given a voice | Sleep, back pain, the doctor's warning |

## Core gameplay loop

Each turn is one year: an event card appears, the player picks a life command from the `life --help` menu, meters change, and the year advances until the character reaches 60 (or dies and uses `life.clone`).

![Core loop: one turn = one year of life](images/core-loop.png)

A full life is about 40 years and 120 cards; stage transitions show a short "what changed" screen between life stages.

## Stats and resources

Five life meters, each 0–100, drive every decision; raising one almost always lowers another, and any meter hitting 0 triggers a crisis event rather than game over.

| Meter | Represents | Starts at | Drifts each year | Crisis at 0 |
| --- | --- | --- | --- | --- |
| Money | Savings, EMIs, financial safety | 20 (tight) / 35 / 50 (comfortable) | − living costs, + salary | Debt crisis: forced job change or selling assets |
| Career | Skills, title, reputation | 30 | −3 if no learning (skills go stale) | Layoff or demotion |
| Family | Closeness with parents, partner, kids | 60 | −5 if family time skipped | Partner ultimatum / estranged child |
| Health | Body and mind, sleep, stress | 80 | −2 per year after 35, −5 in high-stress years | Hospitalisation event, forced break |
| Peace | Meaning, self-respect, happiness | 50 | Moves with ethics choices and regrets | Burnout: lose a year to recovery |

**Hidden values** (not shown, but they shape later events)

- **Integrity:** goes up when you speak up or refuse shortcuts; unlocks the "respected leader" path and certain endings.
- **Network:** goes up with helping colleagues and staying in touch; brings job offers in hard times.
- **Regret log:** a list of specific missed moments (a birthday, a parent's last call) shown in the ending summary.

**Design rules for stats**

- A typical choice moves 2 meters: one up 5–15, one down 5–15.
- Show direction arrows before choosing, not exact numbers, so players weigh choices emotionally rather than doing maths.
- Meters above 90 also cause events (too much career focus triggers "Who are you outside work?").

## Life stages

Six life stages give the game its structure; each has its own themes, characters and decisions.

![Life stages: 6 stages, ages 21–60](images/life-stages.png)

Each stage opens with a short scene and closes with a one-screen recap of what changed in the five meters.

## Decision catalogue

Forty key decisions form the spine of every life; around 80 smaller events and random events fill the gaps between them. Arrows show the main effect: ↑ up, ↓ down.

| # | Stage | Dilemma | Choice A | Choice B | Choice C |
| --- | --- | --- | --- | --- | --- |
| 1 | Campus | First offer: service company now or wait for product company | Take it: Money ↑, Career ↓ | Wait and prepare: Peace ↓, Career ↑ later | Do a master's: Money ↓↓, Career ↑↑ |
| 2 | Campus | Parents want a government job | Sit the exam for them: Family ↑, Career ↓ | Follow your path: Family ↓, Peace ↑ | |
| 3 | Campus | Education loan repayment | Pay aggressively: Money ↓, Peace ↑ | Minimum payments, enjoy life: Peace ↑ now, Money ↓ later | |
| 4 | Campus | Friend Rohan asks you to co-found a startup | Join: Money ↓↓, Career ? (random) | Decline: safe, Network ↓ | Help on weekends: Health ↓ |
| 5 | Campus | Bond period vs better offer | Break bond, pay penalty: Money ↓, Career ↑ | Serve the bond: Integrity ↑, Career ↓ | |
| 6 | Campus | Move to a far city for the job | Go: Career ↑, Family ↓ | Stay local, lower pay: Family ↑, Money ↓ | |
| 7 | Early career | Manager asks you to fake test results to meet a deadline | Refuse: Integrity ↑, Career ↓ | Comply quietly: Career ↑, Peace ↓ | Escalate to Meera: Career ?, Integrity ↑ |
| 8 | Early career | Night-shift support role pays 30% more | Take it: Money ↑, Health ↓↓ | Decline: Money ↓ | |
| 9 | Early career | Learn a new tech on weekends | Yes: Career ↑, Health ↓ | Rest: Health ↑, skills drift | |
| 10 | Early career | First big purchase: bike/car on EMI | Buy: Peace ↑, Money ↓ | Save: Money ↑ | Send money home instead: Family ↑, Money ↓ |
| 11 | Early career | Onsite opportunity abroad for 6 months | Go: Career ↑, Money ↑, Family ↓ | Let Vikram take it: Family ↑, Career ↓ | |
| 12 | Early career | Colleague takes credit for your work | Confront: Integrity ↑, Network ↓ | Let it go: Peace ↓ | Document and tell manager: Career ↑, Network ↓ |
| 13 | Early career | Switch jobs for a 40% hike | Switch: Money ↑, Network ↓ | Stay for promotion: Career ? | |
| 14 | Settling down | Marriage: arranged by family or wait for love | Agree to meet matches: Family ↑ | Wait: Peace ?, Family ↓ | |
| 15 | Settling down | Partner gets an offer in another city | Move for them: Family ↑, Career ↓ | Ask them to decline: Family ↓↓ | Long distance: Health ↓, Money ↑ |
| 16 | Settling down | Buy a flat on a 20-year loan | Buy: Peace ↑, Money ↓↓ locked in | Keep renting and investing: Money ↑, Family pressure ↓ | |
| 17 | Settling down | Wedding budget: lavish or simple | Lavish: Family ↑, Money ↓↓ | Simple: Money ↑, Family ↓ | |
| 18 | Settling down | Release is the same week your first child is due | Take leave: Family ↑↑, Career ↓ | Work remotely from hospital: both partly, Health ↓ | Ship the release: Career ↑, Regret logged |
| 19 | Settling down | Parent has a health scare back home | Fly home for a month: Family ↑, Career ↓ | Send money, visit briefly: Money ↓, Peace ↓ | |
| 20 | Settling down | Move abroad permanently (Singapore/US/Gulf) | Go: Money ↑, Career ↑, Family ↓ | Stay in India: Family ↑, Peace ↑ | |
| 21 | Mid-career | Layoff wave: you survive, your team member doesn't | Fight for them: Integrity ↑, Career ↓ | Stay quiet: Peace ↓ | Refer them elsewhere: Network ↑ |
| 22 | Mid-career | Management track or stay technical | Manager: Money ↑, Peace ? | Architect: Career ↑, Money flat | |
| 23 | Mid-career | Child says "you're always on your laptop" | Block evenings for family: Family ↑, Career ↓ | Promise later: Regret logged | |
| 24 | Mid-career | Doctor warns about BP and weight | Change lifestyle: Health ↑, time ↓ | Ignore: Health ↓ delayed | |
| 25 | Mid-career | Contract role: high pay, no security | Take it: Money ↑↑, Peace ↓ | Stay permanent: stability | |
| 26 | Mid-career | Kids' school: expensive international or local | International: Money ↓↓, Family ↑ | Local: Money ↑, Family ? | |
| 27 | Mid-career | A risky investment pitched by a bank RM | Invest: Money ? (random) | Decline, keep FD: Money steady | |
| 28 | Mid-career | Partner wants to restart their career; who handles home? | Share equally: Family ↑, Career ↓ | You focus on work: Family ↓ | |
| 29 | Peak | Big promotion requires relocation | Accept: Career ↑↑, Family ↓↓ | Decline: Peace ↑, Career plateaus | |
| 30 | Peak | Discover a safety/security flaw your company wants buried | Whistleblow: Integrity ↑↑, Career ↓↓ | Fix quietly: Peace ↓ | Bury it: Money ↑, Peace ↓↓ |
| 31 | Peak | Aging parents need daily care | Move them in: Family ↑, Money ↓ | Hire a carer: Money ↓↓ | Move back home: Career ↓, Family ↑↑ |
| 32 | Peak | Burnout signs | Sabbatical: Health ↑↑, Money ↓ | Push through: Career ↑, crisis risk | |
| 33 | Peak | Return to India after years abroad | Return: Family ↑, Money ↓ | Stay: Money ↑, Peace ? | |
| 34 | Peak | Child wants to study art, not engineering | Support: Family ↑, Peace ↑ | Push engineering: Family ↓ | |
| 35 | Peak | Start your own company at 45 | Do it: Money ?, Peace ? | Stay: safe | Mentor startups instead: Network ↑ |
| 36 | Legacy | Younger engineers ask you to mentor | Give time: Peace ↑, Network ↑ | Too busy: Career ↑ | |
| 37 | Legacy | Early retirement at 52 or work till 60 | Retire: Health ↑, Money ↓ | Keep working: Money ↑, Health ↓ | |
| 38 | Legacy | Parent's final days: you're abroad on a project | Leave now: Family ↑↑ | Finish first: Regret logged (permanent) | |
| 39 | Legacy | Child's wedding or a career-defining conference | Wedding prep fully: Family ↑ | Attend both, half-present: Health ↓ | |
| 40 | Legacy | What do you tell your child about engineering? | "Follow the money" | "Follow your heart" | "Learn from my mistakes" (unlocks reflective ending) |

## Consequences, delayed effects and random events

About a third of choices have a delayed effect that surfaces 2–15 in-game years later, and random life events make each run different.

**Delayed consequences (examples)**

- Skipped the doctor's warning at 36 → heart scare at 44, forced 3-month break.
- Helped a laid-off teammate at 34 → at 48, they are a director and offer you a role when you are laid off.
- Missed many family evenings → at 50, your teenage child won't talk to you; a repair storyline opens.
- Refused to fake test results at 25 → at 40, an audit clears you while others are fired.
- Invested in Rohan's startup → 50% chance it fails, 15% chance of a big payout at 45.

**Random life events** (drawn from a weighted deck each year)

| Type | Examples | Frequency |
| --- | --- | --- |
| Economy | Recession, layoffs, hiring boom, currency fall | 1 in 5 years |
| Family | Sibling's wedding, a new baby, a parent's illness | 1 in 3 years |
| Health | Back pain, accident, pandemic lockdown | 1 in 6 years |
| Luck | Viral open-source project, bonus, a recruiter's dream offer | 1 in 8 years |
| Life | Old friend reconnects, a reunion, a funeral | 1 in 4 years |

**Memory system:** the game tracks flags (e.g. `missed_first_birthday`, `helped_teammate`, `moved_abroad`) that later events reference by name, so the story remembers what you did.

## Endings and the life summary

The game has 12 named endings chosen from final meter values, hidden values and key flags, and every run closes with a shareable life summary card.

| Ending | Main condition | Tone |
| --- | --- | --- |
| The Balanced Life | All five meters between 50 and 80 | Quiet contentment |
| The Corner Office | Career > 90, Family < 40 | Success with an empty house |
| The Family Engineer | Family > 85, Career < 50 | Rich in love, modest title |
| The Founder | Started a company and it succeeded | Triumph with scars |
| The Founder Who Tried | Started a company and it failed, Peace > 60 | No regrets |
| The Homecoming | Returned to India, Family > 70 | Roots found again |
| The NRI Dream | Stayed abroad, Money > 85 | Comfortable but far away |
| The Whistleblower | Exposed the flaw, Integrity very high | Respected, costly |
| The Mentor | Mentored often, Network high | Legacy through people |
| The Burnout | Burnout crisis twice | A warning |
| The Second Chance | Low Family mid-game, repaired by the end | Redemption |
| The Reflective Engineer | Choice 40 "Learn from my mistakes" + 3 or more regrets | Bittersweet wisdom |

**Life summary card** (shown at the end, exportable as an image)

- Final title and years worked; cities lived in.
- Five meter bars at age 60.
- Three proudest moments and three regrets (from the regret log).
- Family line: e.g. "Attended 19 of 24 children's birthdays."
- One closing line written by the game, e.g. *"You built systems that ran for years. Your daughter still remembers the night you came home early."*
- Comparison: "62% of players also chose career over the onsite birthday."

## Real stories pipeline

Target: 50 real stories collected before full content writing starts, with at least 12 adapted into the first release.

1. **Collect:** a 5-minute anonymous form (Google Form or Tally) shared on LinkedIn, WhatsApp groups, alumni groups and Reddit (r/developersIndia, r/cscareerquestions). Questions: your hardest choice, what you chose, what it cost, what you'd tell your younger self, age and branch.
2. **Consent:** a checkbox giving permission to adapt the story; no names, employers or identifiable details are used.
3. **Anonymise:** change names, cities, companies and exact numbers; keep the emotional truth.
4. **Adapt:** turn each story into an event card: setup (2–3 lines), 2–3 choices, effects, and one delayed consequence.
5. **Validate:** show the adapted card to 2–3 engineers and ask "Does this feel real?" Rewrite anything that feels fake.
6. **Credit:** mark the card "Based on a true story" and list contributors (by chosen nickname) in the credits.
7. **Keep collecting after launch:** an in-game "Share your story" link feeds free content updates.

## Art, audio and UI direction

The look is warm, hand-illustrated 2D with a muted palette that shifts with the player's mood, so a small team can produce it.

**Art**

- Style: friendly cartoon characters with round faces and clear moods (happy, worried, sad) on flat 2D scenes; in the prototype they are drawn in code as placeholders until an illustrator draws the final cast.
- Assets needed for v1: about 12 character portraits (3 ages each for main characters), 15 backgrounds (hostel room, office desk, site, hospital, airport, home at night, parents' home), and UI icons.
- Palette shifts: warm tones when Family and Peace are high, cold blue-grey when Health or Peace are low.
- Sourcing options: commission an illustrator (Fiverr/ArtStation), use licensed asset packs, or AI-assisted concepts redrawn by an artist.

**Audio**

- Calm piano and lo-fi score, with Indian instruments (sitar, flute, tabla) for home and family scenes.
- Ambient sound per location: keyboard clicks, office AC hum, rain, pressure cooker whistle, airport announcements.
- Sources: royalty-free libraries first; a commissioned main theme later.

**UI**

- Event card in the centre with a character portrait; 2–3 choice buttons below; five meter bars at the top.
- Year and age shown as a "commit log" timeline at the side (e.g. `2031: commit -m "moved to Singapore"`).
- Mouse, keyboard and touch support; text size options; English first, Hindi second.

## Technical plan

The game is built in Godot 4 with all story content stored as JSON data files, so writers can add events without touching code.

**Architecture**

- **GameState:** current age, stage, five meters, hidden values, flags, regret log.
- **EventManager:** picks the next event by stage, conditions and weights; queues delayed consequences.
- **UI scenes:** title, character creation, event card, stage transition, ending summary.
- **SaveSystem:** autosave after every choice to a local JSON file; 3 save slots.
- **Analytics (opt-in):** anonymous choice counts sent to a small backend to power the "% of players chose" screens.

**Event data format (example)**

```json
{
  "id": "early_007_fake_tests",
  "stage": "early_career",
  "true_story": true,
  "conditions": { "min_age": 24, "requires_flags": [] },
  "speaker": "manager",
  "text": "The release is tomorrow. Two test suites are failing. Your manager says: 'Mark them passed. We'll fix it next sprint.'",
  "choices": [
    { "label": "Refuse", "effects": { "career": -10, "integrity": 15 }, "set_flags": ["refused_fake_tests"] },
    { "label": "Mark them passed", "effects": { "career": 8, "peace": -12 }, "delayed": { "years": 15, "event": "audit_exposes_you" } },
    { "label": "Escalate to Meera", "effects": { "integrity": 10 }, "random": { "career": [-15, 15] } }
  ]
}
```

**Platforms and tools**

| Need | Tool | Cost |
| --- | --- | --- |
| Engine | Godot 4 | Free |
| Version control | Git + GitHub (private repo) | Free |
| Writing and branching | JSON files, later a simple in-house editor or Google Sheets export | Free |
| Art | Krita / Figma / commissioned artist | Free to moderate |
| Audio | Royalty-free libraries, Audacity | Free to low |
| Builds | Godot export templates: Windows, macOS, Linux, Android (iOS needs a Mac) | Free |

## Business model and release plan

Release a free demo (Campus + Early Career stages) first, then sell the full game for about US$4.99 with regional pricing (around ₹199 in India).

**Release order**

1. **itch.io:** free demo, then the paid full game; free to publish, fastest feedback.
2. **Steam:** store page and wishlists opened 3–4 months before launch; US$100 Steam Direct fee per game, recouped after US$1,000 in revenue ([Steamworks](https://partner.steamgames.com/doc/gettingstarted/appfee)).
3. **Google Play:** one-time US$25 developer fee; new personal accounts must first run a closed test with at least 12 testers.
4. **Apple App Store (later):** US$99 per year developer programme, and builds need a Mac.

**Store fees to plan for:** Steam keeps 30% of sales; Google Play and Apple keep 15% for small developers under their reduced-fee programmes.

**No ads, no pay-to-win.** Optional later: paid "Life Packs" of new stories (e.g. Doctor's Life, Teacher's Life) and a free community story update each quarter.

**Marketing**

- Share short clips of dilemmas on LinkedIn, Instagram Reels and YouTube Shorts: "What would you choose?" posts invite comments from real engineers.
- Post the shareable ending card; each share is free advertising.
- Reach engineering colleges, alumni networks and tech communities; offer free keys to story contributors.

## Scope, milestones and risks

Working part-time, version 1.0 is a 6–8 month project; the first playable prototype is the gate before any money is spent on art.

**Milestones** (part-time pace, starting December 2026)

1. **Game Design Document done:** December 2026 (this document).
2. **Story collection form live, 20+ stories:** January 2027.
3. **Godot project set up, core systems working:** January 2027.
4. **Playable prototype** (Campus + Early Career, 15 events, placeholder art): February 2027.
5. **Gate — prototype playtest with 10–20 engineers:** go ahead only if most say "this feels real".
6. **Full content** (40 key decisions, about 80 events, 12 endings): March–May 2027.
7. **Art, audio, UI polish:** May–June 2027.
8. **itch.io demo + Steam page with wishlists:** June 2027.
9. **Full release on itch.io and Steam:** October 2027, including Couples mode; Android after.

**Version 1.0 scope**

- In: 6 life stages, 4 branches (flavour text), 5 meters, 40 key decisions, about 80 events, 12 endings, life summary card, Compare lives, Couples mode (one device, then online), English.
- Out (later updates): Office mode (3–5 players), Hindi and other languages, iOS, "Life Packs", online story submission inside the game.

**Risks**

| Risk | Effect | Mitigation |
| --- | --- | --- |
| Writing too much content | Release never ships | Lock v1 scope; ship the demo first |
| Stories feel preachy or fake | Players don't connect | Real stories + validation by engineers |
| One choice always best | Game feels solved | Balance spreadsheet; playtest stats |
| Art costs grow | Budget overrun | Small cast, reusable backgrounds, asset packs |
| Part-time time limits | Delays | Monthly milestones, small weekly goals |
| Sensitive topics (layoffs, death, health) | Distress for some players | Content note at start; handle with care |

## Open questions and assumptions

These assumptions were made for this draft; each can be changed before prototyping starts.

- [ ] Main branch for v1: Software/IT first, with Mechanical, Civil and Electrical as flavour text — or one branch only to cut scope?
- [ ] Setting: Indian engineer with an optional move abroad — keep, or make it global from the start?
- [ ] Platform priority: PC (itch.io, Steam) first, then Android — confirm.
- [ ] Final title: keep "COMMIT" or choose another?
- [ ] Price: US$4.99 / ₹199 with a free demo — or fully free with optional donations?
- [ ] Team: solo with Claude, or bring in an artist and a second writer?
- [ ] Tone: hopeful and bittersweet (current) — or more humorous?
- [ ] Daily life: two free slots on weekdays and three on weekends — or a real clock with hours?
- [ ] City maps: stylised hand-drawn maps based on the real city (current plan) — or real street maps from OpenStreetMap?
- [ ] Which cities come right after Pune: Bengaluru and Singapore?
