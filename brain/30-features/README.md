# Features

One line per feature. When a feature needs more than a line, copy
[the feature template](../90-templates/feature.md) to `30-features/<name>.md` and link it here.
Code paths are under `kaibigan_flutter/lib/features/`; tests under `kaibigan_flutter/test/`.

| Feature | What it does | Code | Key tests | Data |
| --- | --- | --- | --- | --- |
| Onboarding & auth | Kai intro demo, login/register, password reset, Google OAuth (flagged), companion + language pick, tutorial | `auth_onboarding/` | `startup_routing`, `startup_pages`, `auth_screen`, `app_tutorial_onboarding` | `profiles` |
| Home | Five sections: greeting with "days this week" and one-tap bee check-in, Today (suggestion with a why line, affirmation/letters, highlight), routine + weekly look-back, favorites, learn. Asks for a name once | `home/` | `home_screen`, `home_streak_and_favorites`, `home_calm`, `adaptive_support_recommendation` | `user_activity_stats`, `mood_logs` |
| Journal + AI | Rich journal editor, companion replies, conversation turns, reply starters, saved look-back insights, PDF export | `journaling/` | `ai_journal_experience`, `journal_*`, `pdf_export_flow` | `journal_entries` |
| Mood tracking | Mood, stress, energy, sleep quality, anxiety check-ins; quick check-ins from Home save the mood only (levels unknown) | `mood_tracking/` | `mood_checkin_reflection_emotions`, `home_calm` | `mood_logs` |
| Gentle reminders | Opt-in daily check-in and per-routine local notifications, quiet hours, permission asked at turn-on | `reminders/` | `reminders` | device only, per identity |
| Routines | Morning/midday/night flows, custom routines, auto-offer once per period, progressive runner | `routines/` | `routines_functionality`, `progressive_routine_runner`, `routine_*` | `routine_logs` (+ local config) |
| Sleep | Sleep log flow, tracker, analytics, energy curve, sleep debt | `routines/screens/sleep_*` | `sleep_*` | `routine_logs` |
| Breathing & grounding | Guided breathing, grounding session, mindfulness | `routines/screens/` | `grounding_breathing_features` | `routine_logs` |
| Gratitude Garden | Gratitude as flowers in a 10-slot garden, flower suggestions | `gratitude_garden/` | `gratitude_garden_layout`, `flower_suggestion` | `gratitude_entries` |
| Future Letters | Letters to future self with delivery dates | `future_letters/` | `future_letters_screen` | `future_letters` |
| Affirmations | Affirmation cards | `affirmations/` | `affirmations_feature` | local |
| Comfort Corner | "Need support?" entry (Home header, Settings), talk-to-someone card, breathing, grounding; Akbay Safety Net with per-number call buttons and a trusted contact | `comfort_corner/` | `support_safety_net`, `cozy_ui_system` | trusted contact: device only, per identity |
| Learning hub | Lessons, toolkit, quizzes, Ask Kai, MedlinePlus/PubMed reading | `mental_health_learning/` | `learning_*`, `mental_health_learning` | `learning_progress` |
| Friend Support | Lessons + practice conversations for helping a friend | `mental_health_learning/friend_support/` | `friend_support_*` | `learning_progress` |
| Records | Unified feed of all entries with detail view | `unified_entries/` | `unified_entries_detail`, `same_day_sorting` | all |
| Insights | Weekly wellness analytics in plain language | `insights/` | `wellness_analytics`, `plain_language_insights`, `wellbeing_context` | read-only |
| Weekly reflection | Optional AI weekly reflection on the same summary | `weekly_reflection/` | `weekly_reflection_*` | read-only |
| Journey | "Your Journey" overview | `wellness_journey/` | — | read-only |
| App lock | Optional PIN lock on cold start and after time away, wrong-guess pause, forgot-PIN by sign-out or device erase | `app_lock/`, `core/services/app_lock_service.dart` | `app_lock` | device keystore |
| Settings | Profile, theme, journal appearance, sounds, AI memory, app lock, privacy & data, delete account | `settings/` | `settings_*`, `privacy_data_screen`, `account_settings_isolation` | `profiles`, `user_memories` |
| Offline mode | No-account mode + import to account later | `core/services/offline_*` | `offline_mode`, `offline_account_import`, `offline_account_link_flow` | device |
