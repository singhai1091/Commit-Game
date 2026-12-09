# TODO

Running list of things to build later. Newest at the bottom.

- [ ] **City maps for every city the player can choose.** Pune is done (`game/data/cities/pune.json`). As the game grows, every city a player can pick in setup or move to in the story needs its own map and city file (places, prices, travel, invites, work moments), downloaded on first visit with `life.fetch <city>`:
  - India: Bengaluru, Hyderabad, Chennai, Mumbai, Delhi NCR, and tier-2 home towns (e.g. Indore, Lucknow)
  - Abroad: Singapore, Dubai (UAE), Germany, London (UK), US Bay Area
  - Setup must only offer cities that have a map; until then, fall back to the nearest city that does.
- [ ] **Show the player moving on the map like a live journey.** Today the character walks in a straight line between places. It should travel along the roads at a visible pace, with the vehicle you chose (bike, bus, metro, auto, cab), traffic slowing it at busy times, and a "you are here" marker that follows the trip.
- [ ] **Planning for people working abroad.** The 5-year planning call converts foreign pay to rupees, but doesn't yet apply local tax, pension (e.g. Singapore CPF for PRs, US 401k) or local investment options. Add per-country rules and let the NRI player plan in their own currency.
