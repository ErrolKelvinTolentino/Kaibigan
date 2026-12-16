# Epics and stories: Kaibigan 0 → 100

The working backlog. Born from the [December 2026 UX audit](ux-audit-2026-12.md).
Update the checkbox and the progress line in the same PR that ships a story.

**Status key:** `[ ]` to do · `[~]` in progress · `[x]` done
**Priority:** P0 = must fix before release · P1 = makes it great · P2 = polish

## Progress

| Epic | Priority | Done |
| --- | --- | --- |
| E1 Help is always one tap away | P0 | 5 / 5 ✅ |
| E2 Light and fast | P0 | 4 / 4 ✅ |
| E3 Safe to ship (keys, lock, errors) | P0 | 5 / 6 |
| E4 Reminders that actually remind | P1 | 4 / 4 ✅ |
| E5 A calmer Home | P1 | 5 / 5 ✅ |
| E6 First run that feels like Kai | P1 | 0 / 5 |
| E7 Honest check-ins | P1 | 0 / 3 |
| E8 Empty states that guide | P2 | 0 / 3 |
| E9 Find everything | P2 | 0 / 3 |
| E10 Accessible and bilingual | P2 | 0 / 4 |
| **Total** | | **23 / 42** |

Release-only chores (deploy Edge Functions, keystore, privacy policy) stay on the
[roadmap](../10-project/roadmap.md).

---

## E1 Help is always one tap away (P0)
*As someone having a hard moment, I can reach calming tools and real people from anywhere in the app.*

- [x] **E1-1** As a user, I see a gentle "Need support?" button on Home and in Settings that opens Comfort Corner.
  - AC: visible without scrolling on Home; bilingual; works offline. Shipped as a pill in the Home header and a "Support & safety" section at the top of Settings.
- [x] **E1-2** As a user, I can call NCMH and In Touch straight from the Akbay sheet, with a button per number.
  - AC: `tel:` links (Android `DIAL` query added so they work on Android 11+); copies the number when a device can't call; numbers match `AIService` crisis copy (tested). No SMS: neither line advertises text support.
- [x] **E1-3** As a user, the Home favorite called "Comfort Corner" opens Comfort Corner (today it opens Grounding).
  - AC: label and destination match; Grounding keeps its own card.
- [x] **E1-4** As a user who picks "Struggling" or "Low" in a check-in, I'm offered Comfort Corner and the hotlines right after saving.
- [x] **E1-5** As a user, I can save my own trusted contact (name + number) in Akbay and call them in one tap. Stored on device only.

## E2 Light and fast (P0)
*As a user on a budget Android phone and prepaid data, the app downloads quickly and scrolls smoothly.*

- [x] **E2-1** As a user, I download a small app: compress assets to WebP at the size they're shown.
  - AC: `assets/` under 25 MB total (from ~270 MB); no visible quality loss at 3x. Shipped: images 279 MB → 2.2 MB, `assets/` ≈ 10 MB (the rest is breathing-sound WAVs), web build 318 MB → 55 MB. Script: `tool/optimize_assets.py`.
- [x] **E2-2** As a user, images decode at display size (`cacheWidth`) so lists don't stutter. (`CozyAssetImage` on Home favorites, activity cards, mood bees.)
- [x] **E2-3** As a user, cards show a soft placeholder while art loads instead of a blank box.
- [x] **E2-4** As the team, a test fails if any bundled image is over 500 KB or `assets/` passes 25 MB (`test/asset_budget_test.dart`).

## E3 Safe to ship (P0)
*As a user, my private journal is protected and the app never leaks secrets.*

- [x] **E3-1** As the team, `.env` is no longer a bundled asset; release builds refuse direct AI keys and use only the `kaibigan-ai` Edge Function.
  - AC: `EnvConfig` returns no AI keys outside debug; `run_with_env.dart` strips them for `--release`/`--profile`; tests guard both and the pubspec.
- [x] **E3-2** As a user, I can turn on a PIN app lock in Settings → AI & privacy → App lock.
  - AC: lock on cold start and after 0/1/5 minutes away; growing pause after 5 wrong tries; forgot-PIN path that never deletes data silently. See [ADR 0007](../40-decisions/0007-app-lock-pin-on-device.md).
- [x] **E3-3** As a user, connection errors are in plain words ("Can't reach Kaibigan right now. You can keep using it on this device.") with no project ids.
- [x] **E3-4** As a user, when the server is down the auth screen promotes "Use on this device" as the main button.
- [x] **E3-5** As a user, passwords need at least 8 characters, with a friendly strength hint.
  - Note: the Supabase project's own minimum is set in the dashboard (Auth → Providers → Email); raise it to 8 there too.
- [ ] **E3-6** As a user, I can unlock with fingerprint or face instead of typing my PIN.
  - AC: `local_auth`; Android `FlutterFragmentActivity` + `USE_BIOMETRIC`; iOS `NSFaceIDUsageDescription`; PIN stays as the fallback. Needs testing on a real phone.

## E4 Reminders that actually remind (P1)
*As a user who set a reminder time, I get a gentle nudge at that time.*

- [x] **E4-1** As a user, routine reminder times schedule real local notifications (Android + iOS), and changing or disabling them updates the schedule.
  - AC: daily local notifications at each routine's own time; a time change, turning the routine off or switching language reschedules (only when the plan really changed). Survives reboot (Android boot receiver). See [ADR 0009](../40-decisions/0009-reminders-opt-in-local-inexact.md).
- [x] **E4-2** As a user, I'm asked for notification permission at the moment I turn a reminder on, with a short why.
  - AC: a bottom sheet explains first; "Not now" or a denial leaves the switch off and says where to turn notifications on.
- [x] **E4-3** As a user, I can set an optional daily check-in reminder and quiet hours in Settings.
  - AC: Settings → Gentle reminders (check-in, each routine, quiet hours). Routine settings also has a "Remind me at this time" switch. Web shows that reminders ring on the phone app.
- [x] **E4-4** As a user, reminder copy is kind and never guilt-trips ("A small pause is here if you want it").
  - AC: bilingual; a test checks no reminder says streak, missed, or "don't forget".

## E5 A calmer Home (P1)
*As someone opening the app on a low day, I see one clear next step, not nine sections.*

- [x] **E5-1** As a user, the top of Home has a one-tap mood check-in (the five bees) that saves without leaving Home.
  - AC: saves the mood only, other levels unknown ([ADR 0008](../40-decisions/0008-quick-check-in-leaves-levels-unknown.md)); Struggling/Low brings the E1 support card; "More detail" opens the full check-in.
- [x] **E5-2** As a user, Home shows at most five sections: greeting + check-in, today's suggestion, routine, favorites, learn.
  - AC: Favorites and Activities carousels merged; affirmation and highlight folded into "Today". Shipped order: greeting + bees, Today (suggestion, affirmation/letters, highlight), routine (+ weekly look-back), favorites ("See all" opens every activity), learn.
- [x] **E5-3** As a user, the streak is shown as "days you showed up this week", with no fire and no "0 days" for new users.
  - AC: a quiet week reads "A fresh week".
- [x] **E5-4** As a user, the greeting uses my name (or asks for it once) instead of "Friend".
  - AC: "Hi there" plus "What should Kai call you?"; closing the dialog hides the prompt for good.
- [x] **E5-5** As a user, the adaptive support card explains in one line why it's suggested.
  - AC: the suggestion card is back in "Today" (hidden when there's no recent check-in, since the bees cover that) with a "Why: …" line.

## E6 First run that feels like Kai (P1)
*As a new user, meeting Kai or Ann is the most delightful part of setup.*

- [ ] **E6-1** As a new user, the companion picker shows the welcoming mascot art for Kai and Ann, large, with a short line in their voice.
- [ ] **E6-2** As a new user, the welcome demo uses Kai's listening pose instead of a "K" avatar.
- [ ] **E6-3** As a user, Settings and Profile show my companion's art instead of the word "Kai".
- [ ] **E6-4** As a new user, the language I pick on the welcome screen carries through auth and setup.
- [ ] **E6-5** As an offline user, setup asks what to call me.

## E7 Honest check-ins (P1)
*As a user, the app records how I actually feel, without nudging.*

- [ ] **E7-1** As a user, the mood step starts with nothing selected; Continue is enabled only after I pick.
- [ ] **E7-2** As a user, the emotions list puts feelings that match my mood first (heavy feelings first after "Struggling"/"Low").
- [ ] **E7-3** As a user, I can add a one-line note to a check-in.

## E8 Empty states that guide (P2)
*As a new user, every empty page tells me what to do next.*

- [ ] **E8-1** Records and Journal empty states have a primary button (Write, Check in) and a mascot.
- [ ] **E8-2** Weekly insights with fewer than 3 logged days shows "Here's what to log to see your week" instead of zero cards.
- [ ] **E8-3** Gratitude Garden and Future Letters empty states invite the first entry.

## E9 Find everything (P2)
*As a user, every feature has an obvious home.*

- [ ] **E9-1** Activities grid adds Sleep log, Routines, Comfort Corner and Weekly insights (grouped: Calm now · Reflect · Track · Grow).
- [ ] **E9-2** Journey has an entry point from Home or Records.
- [ ] **E9-3** Activities has a short search or filter for "I want to calm down / reflect / track".

## E10 Accessible and bilingual (P2)
*As a screen-reader user, an older user, or a Filipino-first reader, the app works for me.*

- [ ] **E10-1** Every tappable card and icon has a semantic label (target: all screens in `features/`).
- [ ] **E10-2** Layouts hold at 1.5x and 2x text scale; add a widget test per main screen.
- [ ] **E10-3** Text on illustrations meets WCAG AA contrast (journal banner, favorites badges).
- [ ] **E10-4** Taglish and Filipino copy audit: no English-only strings on auth, companion picker or settings.
