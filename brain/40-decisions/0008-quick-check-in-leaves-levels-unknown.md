# 0008 A one-tap check-in saves only the mood; the other levels stay unknown

- **Status:** Accepted
- **Date:** 2026-12-16
- **Context:** Epic E5-1 puts the five mood bees on Home so a check-in is one tap. A mood log also has stress, energy, sleep quality and anxiety, and until now every log carried all four (the model and the database defaulted them to 3).
- **Options:**
  1. Save the quick check-in with the default 3s.
  2. Make the four levels nullable and save them as unknown (`null`).
  3. Open the full check-in screen instead of saving from Home.
- **Decision:** Option 2. `MoodLog` levels are `int?`; `MoodProvider.logQuickMood` saves `null` for them. Reading a row keeps a missing or out-of-range level as `null`. The `mood_logs` columns were already nullable, so no migration is needed.
- **Consequences:** Follows [0004](0004-honest-analytics.md): analytics skip unknown stress/energy, and the suggestion engine never reads unknown as "high stress" or "low energy". Screens that show levels hide the unknown ones and label the entry "Quick check-in". Full check-ins still save all four levels as before. Code: `mood_tracking/mood_model.dart`, `home/widgets/home_quick_check_in.dart`.
