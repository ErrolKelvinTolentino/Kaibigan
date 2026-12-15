# Glossary

| Term | Meaning |
| --- | --- |
| **Kaibigan** | Filipino for "friend". The app's name. |
| **Kai** | Male bee companion, steady and grounded. Companion id `kai`. |
| **Ann** | Female bee companion, warm and empathetic. Companion id `ann`. |
| **Companion / mascot** | The AI persona a user picks at setup (`features/companion/companion_model.dart`). |
| **Akbay Safety Net** | Safety sheet with crisis resources ("akbay" = arm around the shoulder). `comfort_corner/akbay_safety_sheet.dart`. |
| **Comfort Corner** | Calming space with comfort tools and the safety net. |
| **Gratitude Garden** | Gratitude entries shown as flowers in a stable 10-slot garden. No watering/growth mechanic. |
| **Future Letters** | Letters to your future self, opened on a delivery date. |
| **Routines** | Morning (05–12), midday (12–17), night (17–05) activity flows; may auto-offer once per period. |
| **Records** | Bottom-nav tab showing the unified feed of all entries (`unified_entries/`). |
| **Lessons / Learning hub** | Mental-health lessons, quizzes, "Ask Kai", and Friend Support practice conversations. |
| **Friend Support** | Lessons and practice on how to support a friend who's struggling. |
| **AI memory** | A handful of user-controlled personalization notes (`user_memories`), not a transcript. |
| **Look-back summary** | Saved recap/moments/advice JSON for a journal entry; reopening it makes no new AI call. |
| **Offline mode** | Deliberate no-account mode; records stay on device under the `guest` scope. |
| **Streak** | Days with saved wellness activity (not app opens). A streak ending yesterday still counts today. |
| **Taglish** | Tagalog–English mix, one of the supported tones. |
| **ADR** | Architecture Decision Record, our notes in `40-decisions/`. |
