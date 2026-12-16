# UX audit, December 2026

How this was done: built the web release (offline mode, no AI keys) and walked
every main screen at phone size (390 × 844), then read the code behind what
looked off. Screenshots are in [`../assets/ux-audit-2026-12/`](../assets/ux-audit-2026-12/).
The backlog that came out of it is in [epics.md](epics.md).

## The short version

The art and the cozy tone are genuinely good. The Activities grid, mood bees,
lesson pages and journal paper all look like a real product. What holds
Kaibigan back is not looks, it's **trust and focus**: help is hard to find when
someone is struggling, reminders don't actually remind, the app is ~300 MB,
and Home tries to show everything at once.

## Weakest points, ranked

| # | Weak point | Why it matters | Evidence |
| --- | --- | --- | --- |
| 1 | ✅ *Fixed by E1.* **No always-visible "I need help now".** Comfort Corner and the Akbay hotline sheet are only reachable after saving a journal, or when the AI detects crisis words. | For a mental-health app this is the one thing that must be one tap away on every screen. | `ComfortCornerScreen(` is only opened from `journal_save_reflection_screen.dart:161`. The Home favorite labelled "Comfort Corner" actually opens `GroundingSessionScreen` (`home_screen.dart` favorites list). |
| 2 | ✅ *Fixed by E2.* **Assets are ~270 MB.** Feature icons are ~10 MB each (169 MB for 17), mood bees 34 MB, sleep icons 43 MB. Web build is 318 MB. | Huge download, slow first paint (cards show blank before images decode, see older `output/mobile-home.png`), memory pressure on low-end Android phones common in PH. | `du -sh kaibigan_flutter/assets/*` |
| 3 | ✅ *Fixed by E4.* **Reminders are a fake setting.** Routine settings let you pick a reminder time, but no notification is ever scheduled. `NotificationService.showNotification` is never called. | Users who set a reminder and never get one stop trusting the app, and retention drops. | `grep -rn "NotificationService\." lib` only finds `init()` |
| 4 | ✅ *Fixed by E3.* **`.env` is bundled as a Flutter asset.** Any key in `.env` ships inside every build. (Correction: the AI service already ignored direct keys outside debug via `hasDirectAiProvider`; the leak was the bundled file itself.) | Breaks the "never ship AI keys" rule by default. | `pubspec.yaml` assets list `.env`; `env_config.dart` read it at start-up |
| 5 | ✅ *PIN lock added in E3 (biometrics still to do).* **No app lock.** A private journal with no PIN or biometric lock. | Shared phones are common; journals hold the most private things people write. | No `local_auth` in `pubspec.yaml` |
| 6 | ✅ *Fixed by E5.* **Home is a 9-section scroll** with duplicated content. Favorites and Activities show the same three cards. There is no one-tap mood check-in on Home. A "0 days" fire streak greets new and returning users. | Too much choice for someone who is low. Streak pressure can shame people who missed days. | `04-home-top.jpg`, `home_screen.dart` build |
| 7 | **Mood check-in starts on "Good".** The first step pre-selects Good, and the emotions list always starts with positive words even after picking "Struggling". | Nudges people toward a happier answer, which conflicts with the honest-data rule. | `06-mood-default-good.jpg`, `07-mood-emotions.jpg` |
| 8 | **The mascots are missing where they matter.** The companion picker uses a generic leaf/heart icon, the welcome demo shows a "K" letter avatar, Settings shows the word "Kai" in a circle. The six finished mascot poses are barely used. | The first choice the user makes ("who do you want with you?") is the least charming screen in the app. | `01-welcome-demo.jpg`, `03-companion-picker.jpg`, `10-settings.jpg` |
| 9 | ✅ *Fixed by E3.* **Server error copy is developer-speak.** The register screen shows the Supabase project id and "the project needs to be resumed". "Use without an account" stays a small link even when the server is down. | Confusing and exposes internals; the obvious way forward is hidden. | `02-register-server-error.jpg` |
| 10 | **Empty states are dead ends.** Records ("Your story begins quietly") has no button. Weekly insights shows rows of "0 · 0 days" cards. | New users don't know what to do next. | `08-records-empty.jpg`, `output/mobile-insights.png` |
| 11 | **Things you can't find.** Sleep log, Routines, Comfort Corner, Weekly insights and Journey are not in the Activities grid. | Features exist but feel missing. | `05-activities.jpg` |
| 12 | **Language mixes mid-flow.** Choosing Taglish on the welcome screen, then the auth screen is all English; the companion picker mixes Filipino headings with English subtitles. Offline users are never asked their name and are called "Friend". | Feels unfinished and less personal. | `02`, `03`, `04` screenshots |
| 13 | **Accessibility is thin.** Only ~30 of 164 Dart files use `Semantics`/`semanticLabel`; no large-text tests; light text on busy art (journal banner). | Screen-reader users and older users get a worse app. | grep counts, `09-journal-empty.jpg` |

## Pages, ugliest first

1. Companion picker: generic icons, odd green language chip, lots of empty space.
2. Register screen while offline: grey error box dominates, internals shown.
3. Weekly insights with little data: grid of zeros.
4. Records and Journal empty states: no next step.
5. Settings header: text avatar instead of the mascot.
6. Home: pretty pieces, too many of them.

## What already works well

- Activities grid and mascot illustrations.
- Mood bees and the 3-step check-in structure.
- Lesson reader (idea-by-idea, save, Ask Kai).
- Journal paper surface and "Share with Kai" flow.
- Offline-mode dialog copy is clear and honest.
- Welcome demo lets people try Kai before signing up.
