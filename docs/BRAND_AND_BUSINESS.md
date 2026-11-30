# Brand, studio name and earning plan (owner decisions)

Nothing here is published or registered. Every name below must be checked by the owner before use.

## 1. Studio / publisher name

A quick web search found **no exact match** for the first two names. That is weak evidence, not clearance: check the
trademark registers for your country (and the USPTO / EUIPO if you will sell worldwide), the Play Console developer-name
field, the domain, and social handles.

| Option | Why it fits | Notes |
|---|---|---|
| **Paperkite Games** (recommended) | Matches the warm paper palette and the light, playful tone. Short, easy to spell and say. | No exact match found in a quick search. Similar names exist (Kite Games, Red Kite Games, Paperquest). |
| **Quietmove Games** | Fits calm, think-before-you-move puzzles. | No exact match found. |
| **Sidcool Games** | Already the app id (`com.sidcool.unjam`) and your handle; no new name to register. | Personal brand, harder to grow into a studio. |
| Avoid: anything with "Slot" | Slot-machine / gambling associations; may attract the wrong filters and audience. | |

Placeholders in `site/` are `{{STUDIO_NAME}}`, `{{CONTACT_EMAIL}}`, `{{SITE_URL}}`, `{{POLICY_DATE}}`; `site/fill.sh` replaces them.

## 2. Is a company needed?

Not to publish. Google Play accepts a **personal** developer account (your legal name is shown) or an **organisation**
account (needs a registered business and a D-U-N-S number). A company makes sense once there is revenue to account for,
a second person, or you want your legal name off the store page. Talk to an accountant in your country before earning.
New personal Play accounts may have to run a closed test with a minimum number of testers for a minimum number of days
before production access: **confirm the current numbers on Google's help page**, they change.

## 3. Name conflict to resolve before publishing

A search for "Unjam" finds an existing Rush-Hour-style sliding puzzle called Unjam (project page
`batoucada.github.io/unjam`, which links to a Google Play listing), and an unrelated "Snake Unjam". The full title
"Unjam: The Last Slot" is different, but players searching "Unjam" will see the other game, and the shared word invites
confusion or a complaint. Options: (a) keep the name and accept the overlap, (b) lead the brand with "The Last Slot",
(c) rename now while nothing is published (strings, logo wordmark, launcher label, store text; the app id can stay).
This is an owner decision; I have not changed the name.

## 4. Earning plan (phased, nothing implemented)

The game today has no ads, no purchases, no accounts, no network and no permissions. That is a real selling point, so the
first goal is reviews and retention, not revenue.

| Phase | What | Needs | Trade-off |
|---|---|---|---|
| 0. Launch | Free, no ads, no purchases. Ship, collect ratings, watch retention (day-1/day-7) in Play Console vitals. | Nothing new | No income, but the "no ads, no tracking, offline" positioning is rare. |
| 1. Rewarded hint | Optional "watch an ad for a hint". Only when the player taps; never interrupts play. | Ad SDK/plugin for Godot 4.7 (unverified), `INTERNET` + advertising-ID permission, consent flow (EEA/UK), privacy policy + Data safety update, `Ads` stub already exists in code | Breaks the "no network, no permissions" promise; must be disclosed first. |
| 2. Supporter purchase | One-time "Support the developer" or "Unlimited hints" purchase. | Play Billing plugin, policy update | Small conversion; no content gating needed. |
| 3. Content packs | New stage packs sold as add-ons, built with the existing level generator + audit pipeline. | Billing, new levels, audit | Only worth it if players finish the base game. |

Honest expectations: puzzle-game income depends almost entirely on install volume and retention, and published figures
vary too widely to quote. Decide with your own numbers after phase 0: `revenue = installs x retention x (ad views or purchase rate) x price`.
Google Play's service fee is reduced for small developers; **check the current rate on Play's help page**.

Marketing that costs time, not money: a clear store page (new screenshots and short video), Hindi listing text (already
drafted in `store/PLAY_CONSOLE_PREP.md`, needs native review), sharing the daily-puzzle result line, posting in puzzle
communities, and answering every review.

## 5. Authorship and public traces

The GitHub repository is currently **public**, so source, docs and the full commit history are visible. Commit messages
before this change carry tooling attribution trailers. Making the repo private is the simplest protection; scrubbing the
history requires a one-time rewrite and force-push (owner decision, see the report).
