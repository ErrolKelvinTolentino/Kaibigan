# Kaibigan — guide for Claude sessions

Kaibigan is a cozy Filipino mental-wellness journal (Flutter + Supabase) with
optional AI companions, Kai and Ann. This file is the short version. The full
project knowledge lives in the **second brain** at [`brain/`](brain/README.md).

## Before you start

1. Read [`brain/README.md`](brain/README.md), then only the notes that touch your task.
2. Check [`brain/40-decisions/`](brain/40-decisions/README.md) before changing
   anything that looks odd on purpose (offline mode, AI fallback, analytics rules).
3. Skim the latest entries in [`brain/50-devlog/`](brain/50-devlog/README.md).

## Commands (run from `kaibigan_flutter/`)

```sh
dart run tool/run_with_env.dart --web-port=3000   # run with .env (Chrome default)
flutter analyze --no-pub
flutter test --no-pub                              # or: flutter test test/<file>_test.dart
```

Database: fresh installs use `database/supabase_setup.sql`; upgrades go in
`supabase/migrations/`. Edge Functions live in `supabase/functions/`.

## Rules that matter

- **Saving never depends on AI.** Writing and saving a journal works even if every AI call fails.
- **Crisis guardrails stay on.** Don't weaken `AIService.isCrisisMessage` or the
  Philippine hotline responses (NCMH 1553, In Touch) without an explicit ask.
- **Never ship AI keys in release builds.** Direct Gemini/Groq keys are debug-only;
  release uses the `kaibigan-ai` Edge Function.
- **Bilingual copy.** User-facing text uses `copy('English', 'Filipino')`; keep both.
- **Honest data.** Missing data stays unknown; analytics never invent defaults
  or claim causation.
- The live Supabase project is **Kaibigan** (`mclcasledpioyvmvryzv`). Don't touch
  the other project (InaAgapay Capstone 2) on the same account.

## Keeping the brain current

When you finish meaningful work, update the brain in the same PR:
- new or changed feature → its line in `brain/30-features/README.md` (or a feature note)
- a choice with trade-offs → a new ADR in `brain/40-decisions/`
- what happened and what's next → a dated entry in `brain/50-devlog/`
- shipped a backlog story → tick it and its progress row in `brain/60-backlog/epics.md`
- loose ideas or questions → `brain/00-inbox/inbox.md`
