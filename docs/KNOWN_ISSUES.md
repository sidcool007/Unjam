# Known issues, limitations and unverified items (updated 2026-11-30)

## Before a store release (owner actions)
1. **Repository:** public, with an old working title as its name and tool-named branch; history carries tool trailers. Make it private or use a new private repository, then rewrite the history (`docs/BRAND_AND_BUSINESS.md` §4). Settings changes are not possible from the build environment.
2. **Names:** Traybound / The Nerd Fox Games Studio were checked by web search only. Check trademark registers, a domain, the Play developer-name field and social handles (`docs/BRAND_AND_BUSINESS.md` §1).
3. **Play Console:** account, identity verification, Play App Signing, content rating, data safety, target audience, closed test if required (`docs/PLAY_COMPLIANCE.md`). Nothing has been submitted.
4. **Privacy-policy URL:** `site/privacy.html` exists; it must be hosted at a public URL (`site/README.md`). Only `{{SITE_URL}}` (og:image) is still a placeholder.
5. **Release signing:** the upload key stays with the owner; the manual `Release AAB` workflow builds and signs a bundle (never uploads). Set version `1.0.0` / versionCode `1` before the first upload.

## Not verified
* **Physical device:** never run on a phone. Emulators (Android 10, 14, 15, 16) pass install, scripted play, restart persistence and a random-touch storm; performance numbers are software-rendered (`docs/TESTING.md`).
* **Human play:** no one has played levels 11+ since the harder levels were generated. Difficulty fairness, level order, the hint price ladder (20/30/45/60) and the economy are first guesses; use `docs/TESTER_GUIDE.md` and the in-app play report.
* **Audio:** synthesised sounds/music never judged by ears.
* **Hindi:** not reviewed by a native speaker (UI, stage names and taglines, level names, store text). Devanagari rendering verified on desktop only.
* **Android 15/16 visuals:** emulators pass functionally; screenshots were not inspected.

## Known weaknesses (accepted, measured)
* **Levels 22 and 43** can still be beaten by simple strategies (28% and 20% in the last audit); strict re-rolls produced nothing better. Levels 1–10 and the mechanic-intro levels 11, 15, 21, 24, 27 are easy on purpose. Nine levels sit at exactly 10%.
* **Eternity (stage 21)** has 24 levels (the strict generator rejects most layouts); new Eternity levels take hours to generate.
* **A hint always answers with a legal move.** On a position that can't be finished it goes back (free, not an undo) to the closest earlier position that can, then shows the move; the worst measured hint time is about 1.8 s. The tutorial coach uses the same service.
* **Dead ends are announced only when the player asks for a hint** (the game does not search after every move).
* **Screen readers:** Godot 4.7.1 has no Android accessibility server; board pieces are not announced. Mitigations: unique shapes, large touch targets, reduce-motion, colour-blind palette.
* **No haptics, no ads, no purchases, no network** by decision (vibration and ads would need permissions).
* **Android 16** ignores the portrait lock on screens of 600 dp or more; handled by a centred column (rendered at 1280x800, 800x1280, 720x1600, 480x800).
* **Free CI minutes:** a private repository has limited free Actions minutes; every push runs four emulator jobs (about 15 minutes). Limiting them to manual runs/tags is a decision for the owner.

## Engine/platform facts
* Debug APK about 58 MB (debug template, two ABIs); a release bundle is smaller per device.
* Minimum SDK 24 (Android 7.0), target SDK 36, 64-bit only, 16 KB page alignment verified on every CI build.
