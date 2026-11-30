# Privacy Policy — Traybound: The Last Slot

**Review before publishing (the live copy is `site/privacy.html`; keep both in sync). Fill any remaining bracketed fields. Effective date: 30 November 2026.**
Developer / controller: **The Nerd Fox Games Studio** · Contact: **thenerdfoxgamesstudio@gmail.com**

## Summary
Traybound: The Last Slot ("the app") does not collect, transmit, sell or share personal data. It has no account, no
advertising, no analytics, no crash-reporting service, and no in-app purchases, and it works fully offline.

## What the app stores on your device
To let you continue playing, the app saves a small file in its private storage on your device containing: your level
progress and stars, your in-game coin balance, your sound/music/reduced-motion settings, whether you have seen the
tutorial, and (if you leave mid-level) the current board so you can resume. It contains no name, email, device
identifier, location, contacts, photos or any other personal information. This file never leaves your device and
is not included in Android cloud backups. You can erase it at any time via *Settings → Reset all progress*, or by
clearing the app's storage or uninstalling the app.

## Play statistics and the play report
The app keeps simple play statistics on your device (per level: tries, wins, fails, restarts, undos, hints, best moves, time played; plus launches and days played). They never leave your device by themselves. *Settings → Copy play report* puts them on your clipboard as plain text so you can paste them into a message to send feedback; nothing is sent unless you do that yourself. *Reset all progress* erases them.

## Permissions
The app requests **no Android permissions** (no internet, storage, location, camera, microphone, contacts or notifications).

## Third parties
The app is built with the open-source Godot Engine (MIT licence). The app contains no advertising, analytics or
tracking software development kits (SDKs) and makes no network connections. Google Play itself may process data
about your installation according to Google's own privacy policy; that is outside the app.

## Children
The app does not knowingly collect any data from anyone, including children. [OWNER: state the target age group you chose in Play Console.]

## Changes
If a future version adds features that change this (for example advertising), this policy will be updated first and the
Play Store listing's Data safety section will be updated to match.

## Contact
thenerdfoxgamesstudio@gmail.com · (none published)

*Accuracy basis (internal, remove before publishing):* verified against build `traybound-debug.apk` (versionName 0.1.0):
manifest has 0 `uses-permission`, `allowBackup=false`; dex contains only Android/AndroidX/Kotlin/Godot classes (no ad,
analytics or networking libraries); no networking calls in `src/`. **Re-verify against the final release AAB before publishing.**
