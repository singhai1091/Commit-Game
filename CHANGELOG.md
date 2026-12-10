# Changelog

Every major change gets a version tag on GitHub (Code → Tags, or the Releases page). To get an older version, open its tag or release and download the source ZIP, or the Windows build if the release has one.

**Version tags and their commits** (also in `tag-versions.cmd`, which creates them on GitHub in one go):

| Version | Commit |
| --- | --- |
| v2.5.1 | (next commit) |
| v2.5-preview | a9da133 |
| v2.4-preview | 51b22b5 |
| v2.3-preview | d3ef295 |
| v2.2-preview | 3933601 |
| v2.1-preview | a8180b6 |
| v2.0-preview | 20001c5 |
| v1.0 | fa5549b |
| v0.9 | 21a6775 |
| v0.8 | 5d0cc7a |
| v0.7 | d0ced6d |
| v0.6 | 6ab5c8a |
| v0.5 | 479277b |
| v0.4 | c60bbd1 |
| v0.3 | 7957614 |
| v0.2 | 0e9fc6f |
| v0.1 | 5f843a7 |

How we number versions:
- **v0.x**: prototypes while we find the game.
- **v1.x, v2.x…**: a new major version when the game changes in a big way (for example top-down to 3D).
- **-preview**: an early look at a new direction, not finished.

## v2.5.1 — no more overlapping text (10 Dec 2026)
- **3D signs and name tags declutter themselves:**
  - Signs fade out when you're right next to them or far away.
  - When two labels would overlap on screen, only the more important one shows ("!" first, then names, then shop signs), or the nearer one if they're equally important.
- **Name tags and "!" markers draw on top,** so roofs and awnings no longer cut them in half.
- **Panels no longer cover each other:**
  - Opening the phone or the journal hides the top bar and the TODAY panel.
  - A conversation or review closes the phone first.
  - Messages wrap inside the free space under the top bar instead of running under the TODAY panel.

## v2.5-preview — working abroad as an NRI (10 Dec 2026)
- **Move abroad (`life.checkout <country>`):** say yes to Vikram's onsite and he offers a transfer. You can also ask HR at the office after your first month. There are five offers:
  - Singapore: S$7,500
  - Dubai: AED 22,000
  - Germany: €5,200
  - London: £4,800
  - Austin, Texas: $10,500
- **Local salary slip in the Money app,** using each country's 2026 rules (`data/abroad.json`):
  - Singapore resident tax rates, with no CPF on an Employment Pass.
  - The UAE: no income tax, plus an end-of-service gratuity.
  - Germany: income tax and about 21% social insurance.
  - The UK: income tax, National Insurance and a workplace pension.
  - The US: federal tax, FICA and a 401(k).
  - Each slip shows pay in the local currency and in rupees.
- **NRI banking (`life.remote add nre nro`):**
  - Your resident savings account becomes NRO, and you open an NRE account for money you earn abroad.
  - You can move money from NRE into an FCNR deposit in dollars.
  - Interest: NRE 6.25% tax-free, NRO taxed about 30%, FCNR 4.7% in USD.
  - The rupee drifts about 3% a year with monthly swings.
  - Money you send home (`life.push india`) and your monthly NRE transfer (`life.push nre`) are set with − / +.
- **New India tab** showing your India accounts, savings and pension abroad, the exchange rate since you moved, and how to plan your return.
- **Coming home (`life.checkout india`), after 3 months abroad or more:**
  - Your savings abroad come home with you; the UAE gratuity is paid out.
  - Pensions follow each country's rules.
  - You return as RNOR to an Indian job paying more than before.
  - A CA uncle helps convert your NRE account.
- **New events:**
  - The bank asks you to convert to NRO and update your KYC; ignore it and your account freezes.
  - The rupee hits a record low.
  - Diwali flight home or not.
  - Paperwork after you come back.
- **3 new achievements:** first salary abroad, NRI accounts opened, and Homecoming.
- **Known gap:** the city is still Pune while you live abroad; maps for the foreign cities are on the TODO list.

## v2.4-preview — Money app on your phone (10 Dec 2026)
- **Money app (press M, or use the Bank ATM):** three tabs.
  - *This month:* a salary slip (gross pay, EPF, new-regime income tax, in-hand pay) and where the money goes (rent, food and bills, EMIs, insurance, money sent home, SIP, emergency fund). Change the SIP (`life.add`), money sent home (`life.push india`) and the emergency fund (`life.stash`) with − / +, and pick an investment mix (`life.branch`: Play it safe, Balanced, Growth).
  - *Goals* (`life.diff plan..now`): goals come from your answers in the city (emergency fund, a home, studies, parents' health, a wedding, moving abroad). Each goal shows a progress bar and the monthly amount it needs, and the tab says whether you are ahead of or behind plan.
  - *History* (`life.log --money`): a net-worth chart by month and last month's investment return.
- **Month end every Saturday:** the full salary comes in and every bill goes out. Investments grow at the mix's rate with ups and downs, EPF grows at 8.25% with the employer's match, and EMIs count down. If you overspend, the shortfall comes from your emergency fund.
- **3-month money review with Mentor Rao (`life.review`):** compares your plan with reality. You can raise the SIP, add to the emergency fund or invest spare cash.
- **Choices change your monthly bills:**
  - The phone EMI runs for 12 months; a personal loan adds a 12-month EMI.
  - A rent rise updates your rent.
  - CAT classes add a monthly fee.
  - Selling your SIP stops it.
- 2 new achievements: a full emergency fund, and net worth above ₹1 lakh.
- The numbers come from `data/finance_india.json` (researched December 2026). They are illustrative and not financial advice.

## v2.3-preview — a living day in the 3D city (10 Dec 2026)
- **Day clock:** morning, work (weekdays) or afternoon (weekends), evening, night. The sun, sky and street lights change with the time; sleep at your PG to start the next day. Skipping work costs Career. Weekly payday on Saturdays, wallet in rupees.
- **Mini-games:** bug squash at your TechNova desk (your workday), cricket nets and football with Rohan at the turf, and a chai rush at Raju's stall where you earn tips.
- **Friends who remember:** hearts for Rohan, Meera and Raju; chat once a day; they drift if you ignore them; their lines change with your choices (MBA prep, night shift, relationship, beating Rohan at the nets).
- **Surprises:** monsoon rain (Rohan moves to the chai stall, chai tastes better), Ganpati procession on weekends you can dance in, a stray dog you can adopt by feeding him (Bhidu follows you), the boss calling at 9:40 pm.
- **Your answers come back:** 14 follow-up events days later (`data/consequences.json`), such as the phone EMI hitting your balance, the product-team probation review (needs Career 45), Papa's knee surgery (cashless if you insured your parents), the SIP dip, CAT mock results, Mummy's biodata call, a rent rise, a Germany onsite offer.
- **Collect and unlock:** 7 Pune stamps, 12 achievements, a used bike from Sunny's (press B to ride, much faster), a room upgrade from shared to single, and a journal (Tab) with friends, stamps, your choices and achievements.

## v2.2-preview — questions asked in the city (9 Dec 2026)
- No more long form before you play: "Start my life in Pune" asks only your name and look, then you step off the bus.
- People in the 3D city ask the big questions as you walk: the PG owner (room and rent), HR (degree, then the job offer), Papa on the phone (money for home), Rohan (master's or MBA), the bank kiosk (SIP, insurance, EMI), Meera (relationship), Mrs. Rao (5-year goal).
- Each answer updates your profile and meters straight away and sets flags for later events.
- "!" markers over people with questions; a "Today" list shows what's pending.
- Questions are in `data/encounters.json`. Story mode keeps the full setup form.

## v2.1-preview — colourful KayKit city, better renderer (9 Dec 2026)
- The 3D city is rebuilt from KayKit City Builder Bits (CC0, free from GitHub): colourful buildings with windows, shopfronts and awnings, water towers, proper road tiles with lane markings and zebra crossings, traffic lights, street lights, hydrants, bushes.
- Traffic on every road: sedans, taxis, hatchbacks, station wagons, police cars.
- Forward+ renderer with shadows, ambient occlusion, glow and colour grading (falls back to OpenGL on older PCs).
- Next: animated people from Quaternius (Universal Base Characters + Universal Animation Library), then move the fun from v1.0 into 3D.

## v2.0-preview — 3D street corner (9 Dec 2026)
- Third-person 3D: walk, run and jump around a Pune street corner, camera behind the player like GTA.
- Spice Route restaurant you walk into (tables, kitchen, waiter, order food), Raju's chai stall, Hit-Wicket box turf with a physics football and Rohan in goal, TechNova IT Park, your PG.
- Roads with zebra crossings, traffic that stops for you, people walking, trees and street lights.
- Free Kenney 3D kits (CC0): cars, furniture, nature, blocky characters.
- The title screen now goes into the 3D city. Windows build attached to the release.
- Known gaps: low-poly look; the fun systems from v1.0 are not yet moved into 3D.

## v1.0 — walkable top-down Pune neighbourhood (9 Dec 2026)
- Removed the Mario-style jumping level.
- Walk around a top-down neighbourhood: PG, chai stall, park, temple, gym, office, cricket ground, restaurant, hotel, mall.
- Friends with hearts who remember you (Rohan, Meera, Raju, Vikram); story decisions through people and phone calls.
- Mini-games: cricket nets, office bug squash.
- Surprises: monsoon rain, Ganpati procession, a stray dog you can adopt, the boss calling at night.
- Unlocks: 10 Pune stamps, 10 achievements, a bike; journal (Tab); minimap; weekly payday.

## v0.9 — sounds and the first Windows build
- Button sounds, music jingles (Kenney Interface Sounds and Music Jingles, CC0).
- Windows export preset: a single `COMMIT.exe`.

## v0.8 — life planning at 21
- Career guide (`life.config`): job paths by branch with fresher and 5-year pay.
- 5-year planning call (`life.review`): tax (FY 2026-27), PF, take-home pay, goals, monthly SIP per goal, NRI accounts.
- `data/finance_india.json` with researched rates and sources (Dec 2026).

## v0.7 — daily life on a map of Pune
- Stylised Pune map, 11 places, travel costs, 26 activities, invites, late nights, week summary, habits with `life.add` / `life.commit`, `life.fetch` city download.

## v0.6 — real art, sound and the career counsellor
- Kenney art and sound effects, particles and screen shake, in-world speech bubbles.
- Setup becomes a conversation with Mrs. Rao, the career counsellor.

## v0.5 — player customization
- 51 setup factors (home, education, work, money, family, goals), 3 quick-start characters, starting meters with reasons.

## v0.4 — adventure mode
- Side-scrolling Level 1 (campus to first job) with checkpoints as `life.push` and `life.clone` on death.

## v0.3 — cartoon characters
- Characters drawn in code with moods, simpler screens, big choice cards.

## v0.2 — interactive look
- Illustrated scenes, phone and laptop decisions, merge conflict screen, year recap, clone and ending screens.

## v0.1 — first playable prototype
- Godot project, 15 story events, 3 delayed consequences, life commands, death and 3 clones.
