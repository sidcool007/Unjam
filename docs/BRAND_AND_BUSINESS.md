# Brand, studio name and earning plan (owner decisions)

Nothing here is published or registered. Every name below must be checked by the owner before use.

## 1. Names (chosen by the owner, 2026-11-30)

| Item | Choice | Basis |
|---|---|---|
| Game | **Traybound: The Last Slot** (title 24 chars, limit 30) | Owner's choice. Web searches (2026-11-30) found no game, app or trademark called Traybound; only tabletop game-tray accessories ("Game Trayz") appear |
| Studio / publisher | **The Nerd Fox Games Studio** | Owner's choice. No studio of that name found by web search (similar: Nerd Games, Nerd Ninjas, Nerdhaus Games, Kitsune/fox-named indie studios) |
| Contact email | thenerdfoxgamesstudio@gmail.com | provided by the owner; used on `site/` and for Play Console |
| Application id | `com.nerdfoxgames.traybound` | permanent after the first Play upload |
| Earlier names, rejected | Unjam (an existing Rush-Hour-style game and a "Snake Unjam" use it); Paperkite (live UK trademark application PAPER KITE in classes 9/41/42); Shapenest (browser puzzle game); Slotfold (slot-machine association) | |

**Not confirmed.** I could not query domain registries, social handles, the Play developer-name field or the official trademark registers
from the build environment. Before publishing, the owner must: (1) search the trademark register of the target countries (e.g. UK IPO, USPTO,
EUIPO, India) for TRAYBOUND and MOSSFOLD in classes 9, 41, 42; (2) check a domain (e.g. traybound.com/.app, mossfoldgames.com); (3) check the name is
free in Play Console; (4) check social handles. If any check fails, rename before the first upload (strings, logo wordmark, `project.godot`, presets, `ci/`, `site/`, store text; the id too).

Placeholders in `site/` are `{{STUDIO_NAME}}`, `{{CONTACT_EMAIL}}`, `{{SITE_URL}}`, `{{POLICY_DATE}}`; `site/fill.sh` replaces them. The owner creates the contact email.

## 2. Is a company needed?

Not to publish. Google Play accepts a **personal** developer account (your legal name is shown) or an **organisation**
account (needs a registered business and a D-U-N-S number). A company makes sense once there is revenue to account for,
a second person, or you want your legal name off the store page. Talk to an accountant in your country before earning.
New personal Play accounts may have to run a closed test with a minimum number of testers for a minimum number of days
before production access: **confirm the current numbers on Google's help page**, they change.

## 3. Earlier name conflicts (resolved by the rename)

The old title "Unjam" collided with an existing Rush-Hour-style sliding puzzle of the same name (project page `batoucada.github.io/unjam`, which
links a Google Play listing) and an unrelated "Snake Unjam".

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

The GitHub repository `sidcool007/Unjam` is currently **public**, its only branch carries a tool-named branch name, and its older commits carry tool
attribution trailers and the author name of the tool. From 2026-11-30 new commits use the owner's identity and carry no trailers; the working
files, docs, code and tests were scrubbed of tool references. Changing repository visibility, renaming the default branch and deleting the old
branch are GitHub *settings* operations that the build environment cannot perform (HTTP 403 from the proxy), so they are owner actions:
(A) Settings -> General -> change visibility to Private, and Settings -> Branches -> rename the default branch to `main`; then the history can be
rewritten into one clean commit; or (B) create a new private repository, give the session access, and push a single clean commit there; then delete the old
repository. Option (B) leaves no old objects behind. Note: private repositories have limited free CI minutes (four emulator jobs run on every push) and GitHub Pages
for a private repo needs a paid plan (use Netlify or Cloudflare Pages for `site/`).
