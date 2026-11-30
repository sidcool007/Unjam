# TRAYBOUND: THE LAST SLOT — Single Source of Truth (SSOT)

> **Purpose.** One place that states what the game *is*, what is *verified*, what is *not*, and
> where each fact lives. If another document disagrees with this one, **the code and tests win
> over this file, and this file wins over every other document** — then fix the other document.
>
> **Last verified:** 2026-11-30 · Godot **4.7.1.stable** · version 0.1.0 (code 1; set 1.0.0 before the first store upload) · APK **target SDK 36**, min SDK 24. Re-verify with the commands in §4 and update §1/§9 whenever they change.
> version 0.1.0 (code 1) · APK **target SDK 36**. Re-verify with the commands in §4 and update §1/§9 whenever they change.

---

## 1. Current state at a glance

| Item | State |
|------|-------|
| Overall | **Release candidate. Desktop + GitHub-Actions-emulator verified (Android 10, 14, 15, 16). Not verified on a physical phone. Not published; no Play Console account used.** |
| Gameplay | Complete: 301 levels in 21 stages (levels 11-32 and 81-301 generated with a dead-end filter, tighter move limits; legal-move outline only on levels 1-10), **daily puzzle** (112 pre-verified puzzles, weekday difficulty ramp, streak, no coins), tutorial, undo/restart/hints/coins/save, English + Hindi (Hindi not yet reviewed by a native speaker, needs native review; Devanagari renders correctly in a desktop screenshot, Android rendering NOT verified) |
| Automated tests | **143 / 143 pass**: rules, daily puzzle, localisation (every string, level name and tagline has Hindi), hints (incl. off-path), 31 200-action fuzz, UI fuzz, UI leak soak (150 open/play/close cycles: no node/memory growth), save/economy, campaign, layout (4 phone aspect ratios)/safe-area, contrast, release-config guard, ad gate |
| Level validator | **301 levels, 0 errors, 0 warnings** (exit 0); every recorded solution proven shortest by exhaustive search (daily pool: structural + solution-replay validation in `test_daily`) |
| Debug APK | `build/traybound-debug.apk` (57 906 095 B, SHA-256 `79c31a65…f18f`, built locally 2026-11-30 from the final tree; git-ignored; CI builds the same app as artifact `traybound-debug-apk`): **targetSdkVersion 36**, compileSdk 36, min SDK 24, arm64-v8a + x86_64, portrait, **0 permissions**, v2+v3 signature OK (debug key). |
| Google Play target-API rule | Official page (read 2026-10-16): new apps/updates from 31 Aug 2026 must target **API 36**. **Met by the APK** (was *not* met at target 35 — fixed by Godot 4.6 → 4.7.1). |
| Real device / emulator run | **Emulators VERIFIED on GitHub Actions**: Android 10 (low-end Nexus 5, 1.5 GB), 14, 15 and 16 (Pixel 6) install the debug APK, launch, play level 1 through real taps, restart and keep progress, survive a 3,000-event random-touch storm and a background/foreground cycle, no crash/ANR. **Physical phone never tested** (`docs/DEVICE_TEST_PLAN.md`). |
| Release AAB | **BUILT AND SIGNED ON GITHUB ACTIONS** (manual workflow `Release AAB`, run 46161339539, commit a49f0d6, 2026-11-28): signed with the owner's upload key (kept outside the repo; secrets in GitHub), `jarsigner` "jar verified", manifest package `com.nerdfoxgames.traybound`, 52 157 352 B artifact `traybound-release-aab` (SHA-256 54447c7c7708660f612f71b19fb9b0dbd9e118e1f92f6e4ad23199a20dbc1c57). **Not uploaded to Play, not installed from Play, not tested on a device.** The jarsigner "certificate chain invalid" warning is expected for a self-signed upload key. |
| Play listing assets | Icon 512, feature graphic and 9 phone screenshots in `store/`, regenerated 2026-11-30 from the current game (desktop GL, not device captures). Landing page in `site/` (not published). |
| UI/UX improvement pass (2 rounds) | **VERIFIED** (tests + re-rendered 29 screens): WCAG contrast fixed and locked by tests; amber triangle (deeper fill, 5.1:1 rim) and 3.59:1 tray outline; hint-state, dialog-hierarchy and minimum-slot-size tests; tray rule tags; lock/ice status pills; action-bar order; reward animation; layout on 5:3 / 16:9 / 20:9 / 21:9 windows. Open items listed in `docs/UI_UX_DESIGN_SPEC.md` §13 |
| CI + emulator pipeline | **VERIFIED**: GitHub Actions runs on every push: tests, validator, debug APK (target 36, 0 permissions, adaptive icon, 16 KB zip + ELF alignment, 64-bit), four emulators. Known: on the Android 10 low-end image the self-test timed out twice (once in a docs-only commit) before the waits were raised to 240 s / 150 s; cause never proven; passes since. |
| Colour-blind palette (Settings → Colour-blind colours) | **VERIFIED** by simulation tests: the 5 level types stay ≥ 25 ΔE apart under protan, deutan and tritan (measured ≥ 28); default palette is clearly weaker (red/green ΔE ≈ 12 under deuteranopia). (The old comparison sheet was removed with the outdated design files; re-render with `tools/make_design_screens.gd` after switching the setting.) Not yet seen by colour-blind players |
| Compliance | Play compliance checklist (`docs/PLAY_COMPLIANCE.md`), privacy policy (`site/privacy.html`, `store/PRIVACY_POLICY.md`), Play Console prep (`store/`): **nothing submitted**, owner actions listed in §8 |
| Store readiness | **Ready for human testing; not ready for the store** (owner actions in §8) |

## 2. Identity and constraints (from the brief — fixed)

* Name: *Traybound: The Last Slot* · Engine **Godot 4.x, GDScript** · Android, **portrait**, 2D (GL Compatibility).
* Touch-first, mouse works on desktop. Local storage only. **No** paid engine/plugins/assets, accounts,
  backend, remote API, server calls, or network dependency; plays in airplane mode. No live ads / IAP.
* Original identity, levels and art: all shapes/icons are drawn in code, all audio is synthesised in code.
* Application id: `com.nerdfoxgames.traybound` (permanent at the first Play upload). Game **Traybound: The Last Slot** by **The Nerd Fox Games Studio** (names chosen by the owner 2026-11-30; contact thenerdfoxgamesstudio@gmail.com; availability checked by web search only, see `docs/BRAND_AND_BUSINESS.md`).

## 3. Repository map (what owns what)

| Path | Owns |
|------|------|
| `src/core/board_state.gd` | **The only implementation of the rules** (`BoardState`) |
| `src/core/game_session.gd` | Undo history, restart, PLAYING/WON/FAILED, session (de)serialisation |
| `src/core/solver.gd`, `hint_service.gd` | BFS (optimal) + weighted best-first search; hints from the live position |
| `src/core/level_validator.gd`, `level_library.gd`, `campaign_text.gd`, `stage_theme.gd`, `i18n.gd`, `daily_library.gd`, `play_report.gd` | Level checks · loader (autoload `Levels`) · player-facing text and level names · stage emblem/colour/tagline · English/Hindi strings · daily puzzle pool · plain-text play report |
| `src/services/progress.gd` | Autoload `Progress`: save, unlocks, coins, **hint price ladder**, settings, saved session, daily streak, local play statistics |
| `src/services/audio.gd` | Autoload `Audio`: synthesised SFX + music loop |
| `src/services/ad_service.gd`, `rewarded_ad_provider.gd` | Autoload `Ads` gate + provider interface (no provider ships) |
| `src/ui/*` | Screens (built in code) and components: `studio_splash.gd` + `fox_mark.gd` (opening card), `stage_banner.gd` + `stage_glyph.gd` (stage identities), `settings_panel.gd` (incl. Copy play report), `column_margin.gd` (responsive column + safe area); `scenes/main.tscn` is the only scene |
| `levels/campaign.json` | **The level data** (301 levels) · `levels/daily.json` (112 daily puzzles) |
| `ci/`, `.github/workflows/` | CI scripts and workflows (`docs/CI.md`); `src/services/autotest.gd` is the debug-only on-device self-test |
| `tools/` | dev only: `generate_levels.gd` (+ `level_specs.gd`, `ext_specs.gd`, `daily_specs.gd`), `validate_levels.gd`, `strategy_audit.gd` (+ `strategy_bots.gd`), `difficulty_report.gd`, `stress.gd`, `make_icons.gd`, `make_store_assets.gd`, `make_design_screens.gd` |
| `store/` | Play listing assets + `PRIVACY_POLICY.md` + `PLAY_CONSOLE_PREP.md`; `.gdignore`d, never shipped in the APK · `site/`: static landing page, privacy and support pages (not published) |
| `tests/` | Headless test runner + `test_*.gd` |
| `export_presets.cfg` | "Android Debug" and "Android Release (AAB)" presets |
| `SSOT.md` (this file) | Single source of truth |
| `docs/` | Detail docs (index in §10) |

## 4. How to verify (reproducible commands)

```bash
godot --headless --path . --import                                   # once / after file changes
godot --headless --path . --script res://tests/test_runner.gd        # expect: 143 tests, 143 passed; exit 0
godot --headless --path . --script res://tools/stress.gd -- 240            # soak + save corruption + hint latency; expect STRESS RESULT: PASS
godot --headless --path . --script res://tools/strategy_audit.gd -- 1 301 60 10   # loophole audit: levels a simple strategy beats > 10%
godot --headless --path . --script res://tools/validate_levels.gd    # expect: 301 levels, 0 errors, 0 warnings; exit 0
godot --headless --path . --export-debug "Android Debug" build/traybound-debug.apk
aapt dump badging build/traybound-debug.apk | grep -E "targetSdk|uses-permission"   # expect target 36, no permissions
apksigner verify --verbose build/traybound-debug.apk
```
Toolchain: Godot **4.7.1-stable** + 4.7.1 export templates; JDK 21; `apksigner`/`zipalign`/`adb`/`aapt` from Ubuntu packages in a
minimal SDK folder (`docs/ANDROID.md`). Also green on Godot 4.6 and 4.3 (but their templates target API 35/34 — don't release with them).

## 5. Canonical game facts (constants — must equal the code)

Rules are specified in full in [`docs/RULES.md`](docs/RULES.md). Key facts duplicated here for lookup only:

* **Move:** one object per move, from the **top** of a tray; destination must be non-full, not `source_only`,
  satisfy `accepts` (if set), and be empty **or** have a top of the **same type**. Top object must not be
  **locked** (key type not yet cleared) or **frozen** (`moves < thaw`).
* **Clear:** a tray that becomes **full and single-typed** empties and marks that type cleared (opens its locks).
* **Win:** all trays empty. **Fail:** not won and (`moves ≥ max_moves` **or** no legal move). Undo recovers from fail.
* **Undo:** exact snapshot restore (stacks, move count, cleared set); history up to 400 moves. **Restart:** initial
  snapshot; UI confirms when `moves > 0`.
* **Economy** (`src/services/progress.gd`): start **50** coins · first completion pays **5 + 2 × stars** (7-11 coins) · replays and the daily puzzle pay **0** ·
  stage-completion bonus **+25** once · **hint price per level: 20, 30, 45, then 60** (`HINT_LADDER`; saved; resets when the level is cleared; the free hint after 3 fails/restarts is not counted) ·
  stars: effort ≤ 125 % of par → 3, ≤ 175 % → 2, else 1 (par = shortest solution; effort = moves + undos beyond 2 free ones, levels 1-10 free).
* **Hints** (`HintService`): always a **legal move**. Authored path (instant) → 1.2 s search → otherwise the move from the closest earlier position that can be won, with `rewind` = moves to go back (-1 = restart); the rewind is free and is not an undo (`GameSession.rewind`).
* **Levels:** 301 in 21 stages (counts: Basics 4, Tight Trays 6, Move Limits 4, Locks 6, Special Trays 6, Ice 6, Mastery 8, Veteran 12, Expert 14, Grandmaster 14, Relentless 20, Labyrinth 20, Gauntlet 20, Summit 16, Apex 10, Legend 18, Switchyard 23, Permafrost 22, Citadel 23, Zenith 25, Eternity 24); each stage has an emblem, colour and tagline (`StageTheme`). Move limit = par + max(spec slack, 20-45 % of par). Daily pool: 112 puzzles.
* **Play statistics** (local only): per level tries (a try starts with the first move), wins, fails, restarts, undos, hints, best moves, time; plus launches/days; "Copy play report" in Settings puts a text report on the clipboard. Nothing is sent anywhere.
* **Save:** `user://traybound_save.json` (+ `.bak`), `version: 1` — [`SAVE_FORMAT.md`](docs/SAVE_FORMAT.md).
* **UI:** logical viewport 720×1280, stretch `canvas_items`, aspect `expand`; minimum touch target 96 logical px
  (= 48 dp on a 360 dp phone); Android back button handled (dialog → pause → previous screen → exit). Content lives in a centred column
  (≤ 780 logical px; ≤ 900 on level select) that re-flows on resize/rotation and clears safe-area insets (Android 16 ignores the portrait lock on ≥600 dp screens).

## 6. Requirement traceability (brief sections 1–19)

Legend: ✅ done & verified on desktop · 🟡 done, verification limited · ❌ not done.

| § | Requirement | Status | Evidence / note |
|---|-------------|:--:|----------------|
| 2 | Inspect environment first; preserve existing work | ✅ | Repo was empty; toolchain verified and documented (`docs/ANDROID.md`) |
| 3 | Godot 4 / GDScript / Android portrait / local save / JSON levels / no paid or network deps | ✅ | `project.godot`; manifest has 0 permissions |
| 3 | Monetisation modular, no live ads/IAP | ✅ | `RewardedAdProvider` interface only; `test_services` |
| 4–5.1 | Board of trays/objects, distinct shapes+colours, blocked objects not movable | ✅ | `BoardState`, `Shapes`; fuzz proves blocked objects never pickable |
| 5.2 | One canonical move rule, documented before content | ✅ | `docs/RULES.md`; single implementation; legal-move enumeration = `check_move` (fuzz) |
| 5.3 | Move limits, failure state, restart (+confirm), exact undo, victory, input lock during animation | ✅ | `test_board_rules`, `test_fuzz`, `test_ui_flow`, `test_ui_fuzz` |
| 5.4 | Mechanics introduced gradually, each in a safe level first | ✅ | `test_campaign` (debut order + intro card on each debut level) |
| 6 | Data-driven levels, persistent progress, replayable, locked levels distinct, level select, number/moves shown | ✅ | `campaign.json`, `LevelSelectScreen`, HUD |
| 6 | **30–50 levels, every one with a verified solution** | ✅ | 301 levels (brief asked 30–50; the owner extended the campaign); exhaustive BFS proof per level (`docs/validation_report.txt`) |
| 6 | Validator: counts, impossible states, capacity, reachability, duplicates, diagnostics | ✅ | `level_validator.gd`, `validate_levels.gd`, `test_campaign` (incl. negative cases) |
| 7 | Coins, hints cost, no negative balance, rewards exactly once | ✅ | `test_progress`, `test_ui_flow` (double win callback pays once) |
| 8 | Hint = legal next move, explanation, deterministic fallback | ✅ | `HintService`: always a legal move (authored path, 1.2 s search, else the move from the closest earlier winnable position after a free rewind); price ladder 20/30/45/60 per level; `test_hints*`, `test_ui_flow`, `tools/stress.gd` (0 positions without a move) |
| 9 | Premium original UI; all 10 required screens | ✅ | Splash, menu, level select, tutorial (coach + intro cards), gameplay, pause/settings, complete, failed, hint/recovery dialog, privacy+credits — screenshots inspected |
| 9 | HUD: level, moves/remaining, coins, undo, hint, restart, pause; menu progress indicator | ✅ | `GameScreen`, `MenuScreen` |
| 9 | Responsive portrait, ≥48 dp targets, readable text, non-colour cues, reduce-motion | 🟡 | Contrast enforced by `test_contrast` (text ≥ 4.5:1, coral graphics ≥ 3:1). Rendered at 720×1280, 720×1560, 540×960 and landscape/tablet 1280×720, 1200×1920 (centred column); safe-area maths unit-tested (`test_layout`); **real cutout/OS values untested**; **TalkBack impossible on Godot 4.7.1 (no Android accessibility server)** |
| 10 | Feedback: select, move, invalid, tray clear, win, fail, coin, button; sound+music toggles; works without audio | 🟡 | All present & toggleable; coin reward has a sound and text but **no animated coin counter**; **audio never listened to**; haptics none |
| 11 | Save: unlocks, completed, current level, coins, settings, tutorial, active session; validated; corrupt-safe; save at transitions | ✅ | `test_progress` (round trip, corruption, backup, sanitising, suspend flush, session restore) |
| 12 | Ad architecture, no ads shipped, no double rewards, no fake rewards | ✅ | `test_services` |
| 13 | Modular architecture, single state model, signals, no duplicated rules | ✅ | `docs/ARCHITECTURE.md` |
| 14 | Unit/logic/level tests listed in brief | ✅ | 105 tests incl. suspend/resume, repeated taps during animation, 31 200-action fuzz |
| 14 | Tutorial text accurately describes actual rules | 🟡 | Automated: each intro's promised mechanic exists on its level; every refusal reason has text; rules text covers every mechanic. Wording clarity needs a human playtest (`docs/PLAYTEST_PLAN.md`, not run) |
| 14 | **Android: run on device/emulator, test touch/audio/persistence/navigation, inspect logs** | ❌ | Impossible in this environment; full procedure + empty results table in `docs/DEVICE_TEST_PLAN.md` |
| 15 | Lightweight, no needless permissions, no input duplication | 🟡 | Manifest: 0 permissions; duplicate input guarded & tested; **no on-device perf measurement** |
| 16 | Documentation set | ✅ | §10 |
| 17 | Phases 1–5 | ✅ | §7 |
| 17 | Phase 6: app id, version, icon, orientation, export; debug APK; AAB only if possible | ✅ | Debug APK ✅ (API 36); adaptive icon ✅; orientation ✅; signed AAB built in CI ✅ (upload not done); app id `com.nerdfoxgames.traybound`; version 0.1.0 until the first upload |
| 17 | Phase 7: honest handover | ✅ | This document + README + `docs/KNOWN_ISSUES.md` |
| 18 | Working rules (no placeholder buttons, no hidden failures, progress log) | ✅ | `PROGRESS.md`; no stubbed UI |
| 19 | Definition of done items 1–10 | 🟡 | Items 1–8 ✅; **9 (debug build generated *and tested on a device*) — generated yes (API 36), device-tested no**; 10 ✅ (blockers documented) |

## 7. Phase status

| Phase | Status | Notes |
|------:|:------:|-------|
| 1 Playable prototype | ✅ | Level 1 with final rules. A critical re-review (Phase-1 review) later found and fixed 6 UI defects (§9) |
| 2 Foundation | ✅ | Engine, level format, save, hints, solver, tests |
| 3 Campaign | ✅ | 80 verified levels + daily pool; generator is a dev tool, results frozen as data |
| 4 Visual polish | ✅ (desktop) | All screens, animations, synthesised audio, settings |
| 5 Full QA | ✅ (desktop) | Everything runnable here has been run; device QA impossible here |
| 6 Android prep | ✅ | Debug APK (API 36) ✅, adaptive icon ✅, store assets ✅, signed AAB built in CI ✅ |
| 7 Handover | 🟡 | Written; cannot claim device testing |

## 8. Release blockers and open items (authoritative list)

**Owner actions (not possible from the build environment):**
1. **Repository:** make it private (or use a new private repo), rename the default branch, then rewrite the history; the repo name and branch name still carry an old working title and tool wording (`docs/BRAND_AND_BUSINESS.md` §4). GitHub settings writes return 403 here.
2. **Names:** check TRAYBOUND / THE NERD FOX in trademark registers, a domain, the Play developer-name field and social handles.
3. **Play Console:** account + identity verification, Play App Signing, content rating, data safety, target audience, privacy-policy URL (host `site/`), closed test if the account requires it (`docs/PLAY_COMPLIANCE.md`). Publishing only with the owner's explicit decision; nothing has been submitted.
4. **Release signing:** the owner's upload key and secrets stay outside the repo; the manual `Release AAB` workflow builds and signs a bundle. Set version `1.0.0` / code `1` before the first upload.
5. **Human testing:** forward `docs/TESTER_GUIDE.md` with the APK; collect the in-app play reports; tune levels and the hint prices from them (`docs/PLAYTEST_PLAN.md`).
6. **Native Hindi review** (UI, stage names/taglines, level names, store text) and an audio audition.

**Verification still owed (needs a physical device):** touch feel, frame rate, battery/heat, Hindi rendering, Android 15/16 pixel inspection, cutouts (`docs/DEVICE_TEST_PLAN.md`).

**Accepted/known gaps:** see `docs/KNOWN_ISSUES.md` (levels 22 and 43 above the 10 % loophole bar; Eternity has 24 levels; TalkBack unsupported by the engine; no haptics/ads/purchases by decision; dead ends announced only via Hint).
**Before any ad SDK or purchase:** it would break the "no network, no permissions" promise: update the privacy policy, data safety, consent flow (UMP) and the site first (`docs/BRAND_AND_BUSINESS.md` §3).

### 8a. Status by category (VERIFIED / IMPLEMENTED, NOT VERIFIED / BLOCKED / NOT STARTED)
| Area | Status |
|------|--------|
| Rules, 301 levels (proven solvable & shortest), hints, economy, save/restore, undo/restart | **VERIFIED** (143 tests, validator 301/0/0, soak of millions of random actions, 4,000 corrupted saves) |
| Hints always legal; price ladder; rewind | **VERIFIED** (unit + UI tests; 0 positions without a move in the sampled 216; worst 1.8 s) |
| UI/UX (contrast, tags, stage identities, opening card, Hindi) | **VERIFIED** on desktop renders at 5 sizes + tests; Hindi not native-reviewed |
| API-36 debug APK, 0 permissions, 16 KB alignment, 64-bit, adaptive icon, signature | **VERIFIED** (`aapt`, `apksigner`, CI) |
| Android behaviour | **PARTIALLY VERIFIED**: emulators Android 10 (low-end), 14, 15, 16 in CI (play, restart persistence, touch storm, memory, cold start); physical devices **NOT TESTED** |
| Release AAB | **VERIFIED to build and sign in CI** (§1); upload to Play **NOT DONE** |
| TalkBack | **BLOCKED** by engine (Godot 4.7.1 has no Android accessibility server) |
| Play Console, privacy URL, closed test, names/trademark checks, repo privacy | **NOT STARTED / owner** |
| Human playtest / audio audition | **NOT STARTED** (`docs/TESTER_GUIDE.md`, `docs/PLAYTEST_PLAN.md`) |

### 8b. Remaining blockers by milestone
* **Before sharing with testers:** nothing blocking: send the APK + `docs/TESTER_GUIDE.md`.
* **Before closed testing:** 1-4, a signed AAB from the release workflow, privacy URL, contact email live.
* **Before production:** all of the above + closed-test requirement if it applies + 5/6 + re-verify every declaration against the released AAB.

## 9. Verification history (evidence)

| Date | Event | Result |
|------|-------|--------|
| 2026-10-14 | Campaign generated; validator | 40 levels, 0 errors; shortest-solution proof for all |
| 2026-10-14 | Debug APK on Godot 4.3 / later 4.6 | Signed; 0 permissions; target 34 → **35** |
| 2026-10-15 | Core-gameplay review: random-action fuzz + UI fuzz + visual walk-through | 31 200 rules actions clean; **6 UI defects fixed** (tween drift off-slot, dialog double-fire, restored FAILED session without dialog, stale highlights, stale layout after resize, fixed-pixel toasts) |
| 2026-10-16 | Full re-run; touch targets raised 88→96 px | 67/67 tests; 40/40 levels; APK target 35, no permissions |
| 2026-10-16 | **Release-hardening audit.** Baseline reproduced (67/67, 40/40, APK 35). Official Play page: target **API 36** required since 31 Aug 2026 → APK at 35 was non-compliant | Finding |
| 2026-10-16 | Godot 4.6→**4.7.1** (templates target 36); tests/validator/export re-run | 67/67, 40/40, APK `targetSdkVersion:'36'`, 0 permissions, v2+v3 OK |
| 2026-10-16 | Landscape/tablet stretching found by rendering 1280×720 → responsive column + `insets_from_rects` | `test_layout` (5); renders re-inspected |
| 2026-10-16 | Adaptive icon: 685 px outside safe zone → 0 after scaling; store icon/feature graphic/6 screenshots generated; `store/` excluded from APK | measured + inspected |
| 2026-10-16 | AAB attempt in scratch copy: stops at missing keystore; with throw-away key (deleted) stops at AGP resolution (`dl.google.com` 403) | blockers recorded in `docs/ANDROID.md` |
| 2026-10-16 | New tests: tutorial-claims (+2), release-config guard (4), layout (5); APK dependency scan: no ad/analytics/network libs | **78/78**, validator 0 errors |
| 2026-10-16 | **UI/UX improvement pass** (reviewer findings + own audit): contrast tokens (primary white-on-coral 2.80→4.58, soft text 4.33→5.57, switch labels 2.38→4.80), tray rule-tag badges, lock/ice status pills, Restart moved away from Hint, long toasts stay longer, board sits lower, menu spacers, staged reward animation; 4 aspect-ratio layout tests, intro-once and settings-persistence tests | **91/91**, validator 0 errors, APK target 36 / 0 permissions, 29 screens + PDF regenerated |
| 2026-11-27 | **CI batch.** Container had been reset (Godot reinstalled; baseline 99/99 reproduced). Added debug-only in-app autotest (plays level 1 via real taps, verifies reward/save, then verifies persistence after a restart — run locally on desktop: phase 1 + phase 2 PASS), `ci/*.sh`, `ci.yml` (test → APK+invariants → 2 emulator configs), manual `release.yml` (signed AAB + bundletool/manifest/signature checks, never publishes). Test runner now reports an unparseable test file as a failure (was a hang) | **101/101**; workflows NOT executed (no Actions access) |
| 2026-10-17 | **Second review pass:** baseline reproduced (91/91). Amber triangle: fill `#F5B400→#EAA600` + 50 %-darker thicker rim for that shape only (rim 5.1:1; checked in 6 states); tray outline token `#857D6C` 4 px (2.65→3.59:1). New tests: hint highlight persistence, Undo/Restart clear hints, stale hint never charged, confirmation double-press charges once, ≤ 1 coral primary per dialog, result dialogs non-dismissible, smallest slot ≥ 76 px on all 40 levels (measured 80), amber/tray contrast. Pause position and level-select indicators evaluated and deliberately unchanged | **99/99**, validator 0 errors, APK target 36 / 0 permissions, 29 screens + 23-page PDF regenerated |
| 2026-10-16 | Rendering all 29 screens for the UI spec exposed 2 defects: splash logo mis-positioned, Settings dialog taller than the screen → fixed (`test_layout` +2) | **80/80**; spec written (`docs/UI_UX_DESIGN_SPEC.md`) incl. measured WCAG contrast gaps for review |
| 2026-11-27 | **Content batch.** Campaign 40 → 80 levels (stages 8–10 "Veteran/Expert/Grandmaster"; heavy specs eased where the generator did not converge). **Daily puzzle** (112 pre-verified pool, date-picked, streak, no coins). **Hindi** (language setting; Auto/English/Hindi). Hint search time-capped (level 63 first hint 12.5 s → <1 s); off-path hints fall back to an honest rewind instruction when the search cannot finish (levels 43/63). | 120/120 tests; validator 80/80 |
| 2026-11-28 | **First GitHub Actions run (commit 8434b34).** `Tests and level validation` and `Debug APK and release-invariant checks` **passed on GitHub runners** (independent of the dev container). Both emulator jobs failed at launch: the smoke script started the non-exported `GodotApp` activity directly ("Permission Denial ... not exported"); the manifest's exported launcher is the alias `com.godot.game.GodotAppLauncher`. Script fixed; emulator result for the fix NOT YET VERIFIED. | CI run 46139522140 |
| 2026-11-28 | **CI fixed and verified.** Run 14 emulator failures: smoke script started the non-exported `GodotApp`; now launches the exported alias `GodotAppLauncher` (run 15: API 29 green). API 34 first launch right after install died once (activity destroyed ~0.1 s after resume, engine then force-quit by design); script now waits 20 s after install, retries once on a dead first launch and prints focused diagnostics. **Run 18: all four jobs green, API 34 passed on the first launch (no warning).** Sample size is one run; cause of the earlier death not proven. | CI runs 46139522140, 46140204469, 46143571283, 46144575641, 46145527666 |
| 2026-11-28 | **Owner decisions and first signed release build.** Application id fixed to `com.nerdfoxgames.traybound` (presets, CI scripts, docs; CI run 20 green with it). Owner created the upload keystore on their own machine and stored it as GitHub secrets. `Release AAB (manual)` run 1 succeeded: signed AAB artifact produced and verified (jarsigner verified, package id in manifest). Nothing published. | Actions run 46161339539 |
| 2026-11-28 | **Tester feedback batch.** (1) Green legal-destination outline now only on levels 1-10 (teaching aid); off from level 11 and in the daily puzzle. (2) Difficulty: generator gained `max_trap` (reject layouts random tapping wins too often) and `limit_frac` (tighter move-limit slack); levels 11-32 regenerated harder except 13 and 15 (generator could not satisfy the filter; old versions kept). Validator 80 levels, 0 errors; 121/121 tests. (3) Specs for new levels 81-200 written (`tools/ext_specs.gd`); generation in progress, NOT merged. Decision: no per-move timer. | commits 098d3e6..9adabe4 |
| 2026-11-28 | **Campaign 80 -> 184 levels, harder.** Stages 11-16 ("Relentless, Labyrinth, Gauntlet, Summit, Apex, Legend", 106 generated; ~14 planned big-board levels were not produced and two duplicates removed; renumbered, ordered by solution length inside each stage). Levels 13 and 15 kept their older, easier versions. `test_campaign` difficulty-trend test passes; layout test (smallest slot >= 76 px) passes on all boards incl. 6-slot trays. Final deep validator: 184 levels, 0 errors, 0 warnings; 121/121 tests. **Re-verified on GitHub Actions (run 30, commit 57621ae): tests, APK checks and both emulators (API 29, 34) green with the 184 levels.** No human playtest of levels 11+ beyond the owner's first 15. | commits 0292670..30190f4 |
| 2026-11-29 | **Economy rebalance (tester feedback: too many points).** Start 50 (was 30), hint 50 (was 15), first clear 5 + 2 x stars (was 15 + 5 x stars). Old numbers gave ~300 hints over the campaign, which made hints near-unlimited and undercut difficulty. Also: undo beyond 2 free per level adds one move to the star count (levels 1-10 free); strategy-bot audit tools (`tools/strategy_audit.gd`) added. | commit pending |
| 2026-11-29 | **Loophole audit and fix (owner brief: no exploitable shortcuts, never boring).** New dev tools `tools/strategy_bots.gd` / `tools/strategy_audit.gd`: three human-style bots (match-first, 1-ply greedy, 2-ply greedy) play each level with its real move limit. First audit: 73 of 174 levels (11-184) beaten >25% of the time. Generator gained `max_bot` filter + replacement mode (`-- ids ...`); 33 levels replaced. **Re-audit: 6 of 174 still beaten >25%** (15, 21, 22, 24, 43, 96; 15/21/24 are mechanic-intro levels, 15 at 100%). Also: undo beyond 2 free per level adds a move to the star count (levels 1-10 free); economy rebalance (start 50, hint 50, clear 5 + 2 x stars). Validator 184 levels / 0 errors; 122/122 tests. **Verified in CI: run 41 (commit e4154c3): tests, APK checks and emulators API 29 + 34 green with these levels, economy and undo rule.** Not yet human-playtested. | commits 4e798ac..0b9cb04 |
| 2026-11-29 | **Retention features (owner: improve only what helps).** ACCEPTED and implemented: (1) free hint on a level after 3 fails / mid-level restarts (works with 0 coins, once, then resets); (2) +25 coins the first time every level of a stage is cleared; (3) daily puzzle "Copy result" button (plain clipboard, zero permissions). REJECTED with reasons: per-move timer, skip-level button, haptics (needs VIBRATE), pacing re-order without playtest data, audio changes (cannot be judged here), stats screen for now (no clean place in the menu). Level 15 stays gentle (owner). 127/127 tests; not yet re-run in CI; not playtested. Generation of levels 201-315 (target ~300 total, all must pass the strategy filter) in progress. | commits b76b86b..5b7a937 |
| 2026-11-29 | **Campaign 184 -> 273 levels (stages 17-21: Switchyard, Permafrost, Citadel, Zenith, Eternity; owner brief "continue to 300").** 115 planned; 96 generated under the strategy-bot filter (large boards, strict filter: ~0.5-1 level / 15 min / worker). Strategy audit: 7 of 96 beaten >10% by the match bot (230, 232, 239, 243, 246, 257, 271) were **dropped, not regenerated** -> 89 added. Eternity has only 7 of 23 planned levels. Real total **273, not 300**; nothing padded with easy levels. Six more are beaten 3-10% (186, 189, 219, 235-237) and kept. Deep validator: 273 levels, 0 errors, 0 warnings; 127/127 tests (`test_difficulty_trends_upward` relaxed from "+5 moves" to "not shorter": late stages get difficulty from limits/locks/ice/bot filter, not solution length). Hindi names for stages 17-21 are not yet reviewed by a native speaker. CI: tests, APK checks and API 34 emulator green; the API 29 low-end emulator job passed on 423a31d but its autotest phase 1 timed out (120 s) on the two later docs-only commits (cause not proven; 133 KB campaign JSON parse is not the issue) -> smoke-script waits raised to 240 s / 150 s; **CI run 51 (commit b3d6ad5): all 4 jobs green (tests, APK, API 29 + 34 emulators) with the 273 levels** (one run of evidence; the earlier timeout cause is still not proven). No human playtest of levels 11+. | commits 423a31d.. |
| 2026-11-30 | **Adaptive launcher icon + new icon design; stage identities.** Export presets had EMPTY adaptive-icon paths (launcher showed a square card on round-icon phones): foreground/background/monochrome (Android 13 themed) now set, new 2x2-tray icon, `ci/check_apk.sh` fails if the APK has no `res/*anydpi*/*.xml` (CI run 53, commit d77e196: green). Masks previewed as circle/squircle/rounded/square (not yet seen on a physical phone). Stage identity: `StageTheme` (emblem, accent, tagline for all 21 stages), `StageBanner` in the level list, one-time stage announcement card (not for stage 1; chains before the mechanic intro), emblem in the game top bar, `seen_stages` in the save. Hindi taglines not yet reviewed by a native speaker. 128/128 tests locally. More strict levels (specs 316-363) still generating; campaign count unchanged at 273. | commits d77e196..7464f35 |
| 2026-11-30 | **Campaign 273 -> 301 levels (owner: "continue with remaining 27, no loosening").** 48 more strict specs were attempted (ids 316-363 over new seeds; same filters, nothing loosened); 30 passed. Strategy audit at 10%: 2 of those dropped (a Citadel and an Eternity level, match bot won 17%) -> +28. Final stage sizes: Citadel 23, Zenith 25, Eternity 24 (Eternity is still short of the planned 25+ because its filter rejects most layouts). Deep validator: 301 levels, 0 errors, 0 warnings; 128/128 tests. Level 264 sits at exactly 10% (kept; not above threshold). Not human-playtested beyond the owner's first 15. **CI run 62 (commit e9c70b5): tests, APK checks incl. adaptive icon, and emulators API 29 + 34 all green with the 301 levels.** | commits a5fc4d6..e9c70b5 |
| 2026-11-30 | **Deep audit pass + rename.** Game renamed to **Traybound: The Last Slot**, studio **The Nerd Fox Games Studio** (names chosen by the owner; id `com.nerdfoxgames.traybound`). Earlier working names were dropped because of conflicts with existing games and a live trademark application (details: `docs/BRAND_AND_BUSINESS.md`). Availability of the final names is confirmed only by web search, not registers. Full strategy audit (60 rollouts, 10% threshold): 32 levels flagged; tutorial/intro levels (1-10, 11, 15, 21, 24, 27) kept gentle on purpose; the others regenerated under a strict (never-relaxed) filter with fresh seeds: 22 and 43 could not be improved (see §12.3); 16, 50, 51, 53, 74, 76, 80, 86, 96, 112, 136, 159, 165, 175, 235 and 17, 19, 35 were replaced and re-audited. Stress: 3,195,907 random engine actions over all 301 levels, invariants held (13 k actions/s); 4,000 corrupted/garbage save files: 0 invalid states; hint latency first p95 1 ms, off-path max 1.25 s (31% of off-path states answer with a "rewind" message by design); 150 UI open/play/close cycles: nodes 13->13, orphans 6->6, memory +0.3 MB; campaign.json 143 KB parses in 7 ms. Hindi: level names and the whole Privacy & credits screen were English-only in Hindi mode: fixed + tested. In-app licence texts (Godot + bundled components) added. CI: 16 KB alignment, 64-bit, adaptive icon asserted; emulators Android 10/14/15/16 green (run 46387018560). Screens rendered at 1280x800, 800x1280, 720x1600, 480x800: no clipping. **Emulator performance (CI run 46391997584, software GL, not a phone):** 3,000-event random-touch storm survived on Android 10/14/15/16 (no crash/ANR); cold start 0.8-1.8 s; memory 175-210 MB PSS before and 180-211 MB after the storm (no growth). | commits 512f057..b4726f6 |
| 2026-11-30 | **Final names + opening sequence (owner decisions).** Game **Traybound: The Last Slot**, studio **The Nerd Fox Games Studio**, contact thenerdfoxgamesstudio@gmail.com, application id `com.nerdfoxgames.traybound` (all earlier working names replaced everywhere). New opening: studio card (`StudioSplash` + `FoxMark`: original fox mark drawn in code, glowing outline trace, fill, "THE NERD FOX / GAMES STUDIO / presents", about 2 s, tap to skip, Reduce motion = static 1 s, skipped in debug self-test builds and when the levels fail to load), then straight to the menu. Credits show the studio line. Landing page filled with the studio name, email and policy date; only `{{SITE_URL}}` (og:image) remains until hosting. Name availability checked by web search only (no exact matches found). | commits since e4d4592 |
| 2026-11-30 | **Playtest log + copy review + trace scrub.** Local play statistics (per level: tries, wins, fails, restarts, undos, hints, best moves, time; plus launches/days/daily bucket) kept in the save file (validated on load, cleared by Reset); Settings -> "Copy play report" puts a plain-text report on the clipboard (nothing is sent anywhere; privacy text, site and policy updated). **Background hint search REJECTED after measurement:** of 216 random off-path positions, 42 were on the authored path, 105 got a move from the normal 1.2 s search, 64 were proven dead ends (the hint says so) and only 5 (2.3%) were search timeouts; a longer search would rescue 4 of those 5, not worth a thread + 90k-node memory. This corrects the earlier "31% rewind" figure, which counted dead ends. Microcopy review: "shape" everywhere (was "object"), reset dialog button "Keep my progress", friendlier free-hint line, level 35 renamed "Gridlock" (the earlier name is a trademarked puzzle title), level `stage` values stored as integers. Scrub: stale design PDF/sheets with the old brand removed; keystore-alias examples made generic; old working names removed from docs. 139 tests. Play-statistics counting fixed after code review: a try starts with the first move (not when a level is opened), restarts start a new try, restored finished boards are not re-counted; time kept to 0.1 s. | commits since 9754cac |
| 2026-11-30 | **Hints: rising price + always a legal move (owner decisions).** Price per level 20 / 30 / 45 / 60 (then stays 60; `Progress.HINT_LADDER`), saved, reset when the level is cleared, free hint (after 3 fails) not counted; the Hint button shows the current price ("free" when a free hint is available). A hint now **always answers with a legal move**: if the current position can't be finished (or no way out is found in time) `HintService` returns the move from the closest earlier position that can be won plus `rewind` (moves to go back, -1 = restart); the dialog says so and the button reads "Go back and show hint (N)"; the rewind is free and not an undo for the star count (`GameSession.rewind`). `UNSOLVABLE` remains only for a level whose starting position can't be won (never the case for shipped levels, which are validated). Measured over 216 random off-path positions on the shipped levels: 42 authored, 105 found by search, 69 rewind-then-move, **0 without a move**; worst 1.8 s. 143 tests incl. a UI test of the rewind flow. Prices are a first guess to be tuned from play reports. | commits since f927441 |

Known historical bug to keep in mind: packed arrays stored inside an `Array` alias on assignment in Godot —
`BoardState.clone()` copies explicitly (`test_clone_is_independent`).

## 10. Document index — which file owns which truth

| Topic | Owner |
|-------|-------|
| Overall status, requirement traceability, blockers | **this file** |
| Rules / movement / economy details | [`docs/RULES.md`](docs/RULES.md) |
| Module design and decisions | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |
| Level format, authoring, validator | [`LEVELS.md`](docs/LEVELS.md) · data: `levels/campaign.json` · proof: [`docs/validation_report.txt`](docs/validation_report.txt) |
| Save schema, versioning, recovery | [`SAVE_FORMAT.md`](docs/SAVE_FORMAT.md) |
| Tests and results | [`docs/TESTING.md`](docs/TESTING.md) |
| CI / emulator pipeline | [`docs/CI.md`](docs/CI.md) |
| Device test matrix (physical devices: NOT RUN) | [`docs/DEVICE_TEST_PLAN.md`](docs/DEVICE_TEST_PLAN.md) |
| Human playtest protocol (NOT RUN) + tester page to forward | [`docs/PLAYTEST_PLAN.md`](docs/PLAYTEST_PLAN.md) · [`docs/TESTER_GUIDE.md`](docs/TESTER_GUIDE.md) |
| Play Store compliance checklist | [`docs/PLAY_COMPLIANCE.md`](docs/PLAY_COMPLIANCE.md) |
| Names, studio, earning plan, repo/public traces | [`docs/BRAND_AND_BUSINESS.md`](docs/BRAND_AND_BUSINESS.md) |
| Landing page + privacy/support pages (not published) | [`site/`](site/) |
| Export / toolchain / blockers evidence | [`docs/ANDROID.md`](docs/ANDROID.md) |
| UI / UX / design specification (+ 29 current screens) | [`docs/UI_UX_DESIGN_SPEC.md`](docs/UI_UX_DESIGN_SPEC.md) · images in `docs/design/screens/` |
| Release signing procedure | [`docs/SIGNING.md`](docs/SIGNING.md) |
| Play listing assets, privacy policy draft, console prep | [`store/`](store/) |
| Licences / dependencies | [`ASSETS_AND_LICENSES.md`](docs/ASSETS_AND_LICENSES.md) |
| Limitations | [`docs/KNOWN_ISSUES.md`](docs/KNOWN_ISSUES.md) |
| Pre-publication steps | [`RELEASE_CHECKLIST.md`](docs/RELEASE_CHECKLIST.md) |
| Chronological log | [`../PROGRESS.md`](PROGRESS.md) |

## 11. Maintenance rules for this document

* Change §1, §6–§9 in the **same commit** as any change that alters them (tests count, level count, constants,
  blockers, versions). Numbers here must be reproducible with §4.
* Never mark an item ✅ unless a test, validator run, or inspected artifact proves it; use 🟡/❌ and say why.
* Constants in §5 must match the code; when they diverge, fix this file (or the code) immediately.

---

## 12. Upgrade and fix handbook (read before changing anything)

### 12.1 Where things live
| Change | Files | Then run |
|---|---|---|
| Rules (what moves are legal, win/fail) | `src/core/board_state.gd`, `game_session.gd`; text in `campaign_text.gd` + `docs/RULES.md` | tests, fuzz, validator, regenerate nothing unless rules change solutions |
| Levels (add/replace) | generator `tools/generate_levels.gd` (modes: `-- first last out.json`, `-- ids 12,34 out.json [salt [strict]]`), spec tables `tools/level_specs.gd`, `ext_specs.gd`, `daily_specs.gd` | merge JSON into `levels/campaign.json` (one level per line), `strategy_audit.gd` (60 rollouts, 10%), `validate_levels.gd`, tests, `difficulty_report.gd` |
| New stage | `CampaignText.STAGES`, `StageTheme.THEMES` (emblem, colour, tagline), `StageGlyph.paint` (symbol), `I18n.HI` (name + tagline), `site/index.html` chips | `test_i18n`, screenshots |
| Any visible string | wrap in `tr()`; add Hindi to `src/core/i18n.gd` `HI` (key = exact English) | `test_i18n` fails if a key is missing |
| Economy | constants in `src/services/progress.gd`; `docs/RULES.md` | `test_progress`, `test_features`, `test_ui_flow` |
| Save format | `Progress.to_dict/apply_dict`, `docs/SAVE_FORMAT.md`. Loading must never crash on bad data (4,000-file corruption run) | `tools/stress.gd`, `test_progress` |
| App name/id | `project.godot`, both presets in `export_presets.cfg`, `ci/*`, `.github/workflows/*`. The id is permanent once uploaded to Play | `ci/check_apk.sh` |
| Version | `project.godot config/version`, both presets (`version/name`, `version/code`); code must increase every upload | AAB workflow |

### 12.2 Verification you can trust (and what each proves)
`tests/test_runner.gd` (143 tests) -> `tools/validate_levels.gd` (exhaustive proof every recorded solution is shortest) -> `tools/strategy_audit.gd`
(three human-style bots; flags exploitable levels) -> `tools/stress.gd` (soak, corruption, hints) -> GitHub Actions (`ci.yml`: APK facts, 4 emulators incl. a
3,000-event random-touch storm). Read CI evidence from the build environment with `gh api repos/sidcool007/Unjam/actions/jobs/<id>/logs` (artifact
downloads are blocked there); put anything you need to see into the job log, not only into artifacts.

### 12.3 Known limitations and watch list
1. **Levels deliberately easy:** 1-10 and the mechanic-intro levels 11, 15, 21, 24, 27 (a simple strategy can win them). Level 16 was re-rolled and now scores 5%. **Levels 22 and 43 remain above the 10% bar** (28% and 20% when last measured): strict re-rolls either produced nothing that passes the filter (22, two seeds) or a worse level (43: 30%); try again later with `-- ids 22,43 out.json <new salt> strict`. Levels at exactly 10% (17, 143, 151, 155, 186, 219, 235, 244, 264) are kept.
2. **Hints:** about a third of off-path positions answer "rewind to an earlier position" instead of a move (search is capped at 1.2 s so the UI never freezes).
3. **Eternity (stage 21)** generation is slow (minutes per level) and rejects most layouts; budget hours for any new Eternity levels.
4. **Hindi** is not native-reviewed (UI, stage names/taglines, level names, store text).
5. **Not verified:** physical device; visual inspection on Android 15/16 (emulators pass functionally); Hindi font rendering on a real Android device.
6. **Android 10 low-end emulator** timed out twice in the past; raised waits; if it recurs read the logcat evidence in the job log before raising timeouts again.
7. **Names:** availability checked by web search only; owner must check registers/domains/Play developer name (`docs/BRAND_AND_BUSINESS.md`).
8. **Offline and capacity:** no network code, no INTERNET permission, no server. There is no concurrent-user limit to size; downloads are served by Google Play.

### 12.4 Public traces and repository
Older commits (88) carry tool attribution trailers and a tool author name; the only branch has a tool-named branch name; the repository is **public**. New commits (from 2026-11-30) use the owner identity (`sidcool007`) and no trailers. Making the repo private, renaming the default branch and rewriting history need GitHub settings writes that the build environment cannot do (403): owner action, options A/B in `docs/BRAND_AND_BUSINESS.md` §5.
