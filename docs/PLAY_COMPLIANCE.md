# Google Play compliance checklist (Traybound: The Last Slot)

Status words: **VERIFIED** (checked by a test/CI run, evidence named), **OWNER** (needs the owner's account/decision),
**CONFIRM** (a Google rule that changes over time: re-read the official Play Console help page before submitting; I could not
open play.google.com from the build environment), **N/A**.

## A. Technical requirements
| Requirement | Status | Evidence / action |
|---|---|---|
| Target API level meets the current Play rule | **VERIFIED** target 36 (Android 16) | `aapt dump badging` in CI (`ci/check_apk.sh`); **CONFIRM** the rule for your submission date |
| Android App Bundle (.aab) | **VERIFIED** builds | `release.yml` builds and signs a bundle with the owner's upload key (never uploaded by me) |
| 64-bit native code | **VERIFIED** arm64-v8a + x86_64 only | CI badging `native-code` |
| 16 KB page-size support (required for Android 15+ targets) | **VERIFIED** | CI run 46387018560: `zipalign -c -P 16` OK and every native library's ELF LOAD segments >= 0x4000; `ci/check_apk.sh` fails the build otherwise |
| No dangerous / unneeded permissions | **VERIFIED** zero `uses-permission` | `ci/check_apk.sh` |
| Runs on current Android | **VERIFIED** emulators Android 10 (low-end), 14, 15, 16: install, launch, scripted play, restart persistence, background/foreground, random-touch storm without crash | CI `emulator` jobs (`ci/emulator_smoke.sh`). Not tested on a physical phone |
| Adaptive icon (round/squircle/square launchers) + themed monochrome icon | **VERIFIED** present | `ci/check_apk.sh` (`res/mipmap-anydpi-v26/icon.xml`) |
| Large screens / foldables (Android 16 ignores portrait lock on >= 600 dp) | **VERIFIED by render** | landscape 1280x800, portrait 800x1280, tall 720x1600, small 480x800 renders: content stays centred, nothing clipped (see `docs/TESTING.md`) |
| Edge-to-edge / display cutouts | **VERIFIED** Android 10 emulator with a cutout overlay; code uses the display safe area (`src/ui/ui_theme.gd`) | Android 15/16 visual not inspected (artifacts not readable from the build environment) |
| Min SDK | 24 (Android 7.0) | declared; exercised on 29+ only |
| Offline | **VERIFIED** no INTERNET permission, no network code | CI + `grep` of `src/` |

## B. Play Console forms (answers prepared; they must match the final bundle)
| Form | Answer |
|---|---|
| App access | All features available without login |
| Ads | No ads |
| In-app purchases / price | None / free (see `docs/BRAND_AND_BUSINESS.md` before changing) |
| Data safety | Collects no data, shares no data, nothing transmitted. Data deletion: reset in-app or uninstall |
| Privacy policy URL | **OWNER** publish `site/privacy.html` at a public URL (see `site/README.md`) |
| Content rating (IARC) | No violence, sexual content, profanity, drugs, gambling (the game has no real or simulated gambling), user-generated content, or sharing: expect the lowest tier. **OWNER** completes the questionnaire |
| Target audience | **OWNER**. Recommended 13+ / general audience; selecting under-13 brings Families Policy obligations (**CONFIRM**) |
| Advertising ID | Not used |
| Government / health / financial / news / COVID | No |
| Export compliance | Standard (no custom cryptography) |

## C. Store listing
Title 24 chars (limit 30). Short description <= 80, full description <= 4000: drafts in `store/PLAY_CONSOLE_PREP.md`.
Assets in `store/`: icon 512x512, feature graphic 1024x500, phone screenshots 1080x1920 (rendered by the real game on a
desktop GL context, not device captures). Optional but useful: 7-inch and 10-inch tablet screenshots, a short video.
Contact email **OWNER** (you said you will create it). Developer name = studio name (**OWNER**: chosen *The Nerd Fox Games Studio*, availability unconfirmed).

## D. Account and release process (OWNER)
1. Developer account: identity verification (ID, address, phone) and fee (**CONFIRM** current amount). Personal accounts may need a closed test with a minimum tester count for a minimum number of days before production (**CONFIRM** both numbers in the console dashboard).
2. Enrol in Play App Signing; upload the AAB signed with the upload key from `docs/SIGNING.md`. Keep the keystore and passphrase backed up in two places.
3. Closed/internal test first; fix; then production. Review time is Google's.
4. Version: set `1.0.0` / versionCode 1 before the first upload (both export presets and `project.godot`).

## E. Legal / IP
* App name and studio name: web searches found no exact conflicts (details in `docs/BRAND_AND_BUSINESS.md`); **OWNER** must check the trademark registers for the target countries, the Play developer-name field, the domain and social handles.
* Third-party code: Godot Engine (MIT) plus the components bundled in it. Full licence texts are shown in the app (Privacy & credits, "Open-source licences"). No third-party art, music, fonts or sound files are bundled.
* The Hindi text is not yet reviewed by a native speaker.
* Generated content: levels are produced by a seeded generator and checked by an exhaustive solver; there is no runtime machine-generated content or user-generated content.
