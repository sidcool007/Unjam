# Testing

## Automated (all run headless, no device needed)

```bash
godot --headless --path . --script res://tests/test_runner.gd     # exit code 1 on failure
godot --headless --path . --script res://tools/validate_levels.gd # exhaustive level proof
```
`tests/test_runner.gd` discovers `tests/test_*.gd`; each `test_*` method may `await`
frames. UI tests drive the real `GameScreen` with taps.

### Latest results (Godot 4.7.1.stable, 2026-11-27)
* **127 tests, 127 passed, 0 failed** (exit code 0)
  * `test_daily` (7): date→weekday/pool-index mapping, streak rules (consecutive, gap reset, same day, persisted, bad data ignored, lapsed streak shown as 0), daily screen win gives no coins and leaves campaign/session untouched, the shipped 112-puzzle pool validates and ramps Monday→Sunday.
  * `test_i18n` (7): every campaign/UI string has Hindi, format specifiers preserved, no absurd length growth, locale switching, language setting persists and bad values fall back to auto.
  * `test_hints_campaign` also: after leaving the authored path every level yields a legal hint or a truthful rewind instruction (undoing that many moves really returns to the authored path); worst off-path hint ≈1.3 s.
  * `test_board_rules` (14): legal/illegal moves, match rule, full trays, clear rule,
    reserved & one-way trays, locks (unlock on clear), ice (thaw by move count), move
    limit failure, deadlock failure, exact undo, undo after failure, restart, clone independence.
  * `test_progress` (15): defaults, reward exactly once, replay pays nothing but can
    raise stars, unlock chain, bad level ids, coin spending never negative, save/load
    round trip, corrupted file, backup recovery, field sanitising, version rejection,
    completed⇒unlocked, **suspend flush + resume restore of an in-progress session**,
    rejection of mismatched session data, no re-fired win/fail signals on restore.
  * `test_hints` (4) + `test_hints_campaign` (1): hints are always legal, following hints wins,
    dead ends are detected without charging, no hint after finishing; hint-following wins
    **all 301 levels** (worst first-hint time ≈70–80 ms on desktop).
  * `test_campaign` (12): ≥30 levels, every level validates and its solution replays, no
    duplicates/near-duplicates, move limits feasible, mechanics debut one at a time with an
    intro card, difficulty ramp, ids/stages ordered, level 1 trivial, recorded solutions of
    levels 1–10 optimal, validator rejects bad levels.
  * `test_ui_flow` (5): **repeated taps/undo during an animation change nothing**, full play-through
    pays the reward once (extra win callbacks pay nothing), bad tray index harmless,
    hint charging rules (never overspends), restart asks for confirmation only with progress.
  * `test_fuzz` (4): 31 200 random taps/moves/undos/restarts over all 301 levels with invariants after every
    action (capacity, object conservation, status vs model, exact undo, restart, legal-move enumeration
    vs `check_move`, blocked objects never pickable); win on the final allowed move; undo across clears/locks/ice.
  * `test_ui_fuzz` (4): random taps (also hammering during animations), undo, restart, hint and pause on 7
    levels; after every idle point the view must mirror the model exactly (objects, positions, highlights, dialogs).
  * `test_layout` (10, incl. smallest slot ≥ 76 px on every level): safe-area/cutout arithmetic, responsive column, splash centred, dialogs fit, rule tags never collide with the tray above, board + action buttons + trays fit on 5:3, 16:9, 20:9 and 21:9 windows with ≥96 px buttons and no overlapping trays (SIMULATED geometry, not a device).
  * `test_release_config` also covers: autotest inert without its trigger and in release builds; CI workflows exist, hold no literal secrets, release workflow is manual-only and never publishes.
  * `test_contrast` (10, incl. Machado CVD simulation of the colour-blind palette, its rim visibility, and the setting switching palettes). Earlier: `test_contrast` (6): WCAG ratios of the real design tokens (text ≥ 4.5:1, coral graphics ≥ 3:1, tray outline ≥ 3:1, every object rim ≥ 3:1 on the tray, amber triangle improved but still amber and distinct from the orange cross, only amber gets the thicker rim).
  * `test_release_config` (4): identity/version consistent across presets and project, 0 permissions, no credentials in tracked config, AAB preset sane.
  * `test_campaign` also checks that each intro card's promised mechanic really exists on the level that shows it (+2 tests).
  * `test_ui_flow` also covers: reward animation ends on the exact values, Reduce motion shows them at once, Restart is not adjacent to Hint, intro cards show once and never again, double-pressed dialog buttons run once.
  * `test_ui_flow` (18) additionally proves: hint highlight persists until the next interaction; Undo/Restart leave no stale hint; a stale/illegal hint is never charged; double-pressing the hint confirmation charges once; each dialog has ≤ 1 coral primary and the destructive restart uses the danger style; win/fail dialogs are not dismissible.
  * `test_progress` also covers all three settings persisting across a restart.
  * `test_services` (4): ad gate grants at most once, never without a request, never faked;
    audio safe with unknown/disabled sounds.
* **Level validator:** 301 levels, **0 errors, 0 warnings**; exhaustive BFS proved every
  recorded solution is the shortest (see `validation_report.txt`).
* **Runtime log** of a 400-frame launch under Xvfb: no script errors or warnings other than
  the sandbox having no audio device / vsync.
* Screens (menu, levels, gameplay on several levels, hint, win, fail, pause, settings,
  intro) were rendered under Xvfb at 720×1280 and inspected visually.

## What was NOT tested
* No physical device or Android emulator was available (the SDK/system images could not be
  downloaded in this environment). The debug APK builds, signs and its manifest was
  inspected (portrait, zero permissions), but it has **never been launched**.
* Audio was synthesised and checked only for build/play calls — nobody has listened to it.
* Real touch input, haptics-free feedback, display cutouts/safe-area insets, back button,
  suspend/resume on a real OS and low-end performance are untested on hardware.
* Human playtesting of difficulty (the ramp is verified by solver metrics only).

## Device testing
See **`docs/DEVICE_TEST_PLAN.md`** (full matrix, adb commands, results table — every row currently NOT RUN) and
**`docs/PLAYTEST_PLAN.md`** (human playtest, levels 1–10, not run).

## Manual device test procedure (short form)
1. `adb install -r build/traybound-debug.apk`; launch *Traybound*. Confirm portrait lock (rotate device).
2. Airplane mode ON; play level 1 with the tutorial coach; confirm win dialog, +30 coins.
3. Tap rapidly during a move: no double moves, undo disabled while animating.
4. Settings (pause menu): sound/music/reduce-motion toggles work immediately.
5. Mid-level, press Home, swipe the app away, relaunch: *Continue* resumes the same board, move count and Undo history.
6. Complete levels 1–4 and verify the next level unlocks; locked tiles show a padlock and a toast.
7. Level 15 (padlock) and 27 (ice): read the intro cards; verify lock opens on clearing the named shape, ice counts down.
8. Hint with <15 coins → "Not enough coins", no charge; with coins → highlights source and destination, coins −15.
9. Back button: closes dialogs, game → pause menu, level select → menu, menu → exits.
10. Check a notched/cutout device: top bar and bottom buttons not obscured.
11. `adb logcat -s godot` for errors during the above.


## Stress, performance and compatibility (2026-11-30)
* Hint answers on 216 random off-path positions (before the rewind change): 42 on the authored path, 105 found by the 1.2 s search, 64 proven dead ends, 5 timeouts. After the change every one gets a legal move (69 via "go back, then move"); `tools/stress.gd` fails if any position gets no move.
* `tools/stress.gd -- 240`: 3,195,907 random engine actions over all 301 levels, invariants held (about 13,000 actions/s); 4,000 corrupted or garbage save files, 0 invalid states; first hint <= 1 ms on every level; worst off-path hint 1.25 s (search capped at 1.2 s); `campaign.json` (143 KB) parses in 7 ms.
* `tests/test_leaks.gd` (every CI run): 150 open/play/close cycles of the real game screen, nodes 13 -> 13, orphan nodes 6 -> 6, static memory +0.3 MB.
* CI emulators (`ci/emulator_smoke.sh`, Android 10 low-end, 14, 15, 16): install, launch, scripted play, process-restart persistence, background/foreground, a 3,000-event random-touch storm without crash/ANR; cold start 0.8-1.8 s; memory 175-210 MB PSS before and 180-211 MB after the storm. Software-rendered emulator numbers, not a phone.
* Screen sizes rendered on desktop GL: 1280x800, 800x1280, 720x1600, 480x800: centred, nothing clipped.
* Not covered: physical-device frame rate, battery, thermal, long-session (hours) soak on a device, Android 15/16 pixel inspection.
