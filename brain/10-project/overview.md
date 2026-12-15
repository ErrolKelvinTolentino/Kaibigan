# Project overview

**Kaibigan** ("friend") is an AI-assisted, localized mental-wellness companion
for Filipinos. It's a cozy journal first: writing and saving always work, and
the AI companion is optional on top.

## Who it's for

Filipino users who want a gentle, private place to journal, track mood and
sleep, build routines, and learn how to support themselves and friends, in
English, Filipino or Taglish.

## Core promises

- **Journal first, AI second.** Saving never waits on or depends on AI.
- **Safe by default.** Crisis language gets an immediate, grounded response with
  24/7 Philippine hotlines instead of a normal AI reply.
- **Private and in control.** Offline mode works with no account; AI memory is
  user-controlled and can be paused; accounts can be deleted.
- **Honest insights.** Analytics describe what's recorded, mark gaps as unknown,
  and never claim one thing caused another.
- **Local and warm.** Bilingual copy, two bee companions (Kai and Ann), cozy UI.

## Status (Dec 2026)

Feature-complete for the capstone demo: journal + AI, mood, sleep, routines,
gratitude garden, future letters, affirmations, learning hub with practice,
weekly reflection, insights, offline mode and account import. QA test cases
and final project documentation exist (see [sources](sources.md)).
Release work remaining is on the [roadmap](roadmap.md).

## Tech at a glance

Flutter (Provider state), Supabase (Auth, Postgres with RLS, Edge Functions),
Gemini with Groq fallback for AI. Details in [architecture](../20-architecture/app-structure.md).
