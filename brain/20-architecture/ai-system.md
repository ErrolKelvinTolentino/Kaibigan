# AI system

## Flow
1. Journal is saved first. AI is optional and runs after.
2. `AIService` (`core/services/ai_service.dart`) checks the text for crisis
   language **before** any model call. A crisis gets a fixed, compassionate
   response with 24/7 PH hotlines (NCMH 1553 / 0917-899-8727, In Touch
   0917-800-1123 / (02) 8893-7603). Helping-a-friend crises get a variant.
3. Otherwise it builds a prompt with companion persona (Kai/Ann), language
   tone, and *relevant* AI memories, then calls a provider.
4. Model output includes a structured safety level (`none | concerning | crisis`).

## Providers
- **Gemini first, Groq fallback.** Default models: `gemini-3.5-flash-lite`,
  fallback `openai/gpt-oss-120b` on Groq.
- **Debug builds:** may call providers directly with keys from `.env` (demo only).
- **Profile/release builds:** always the `kaibigan-ai` Edge Function, which
  enforces JWT auth, input limits, ~6 req/min per user per instance,
  fallback, and doesn't log or store journal text or responses.
See [ADR 0001](../40-decisions/0001-gemini-first-groq-fallback.md).

## AI memory
`AIMemoryService` keeps a small set of personalization notes in `user_memories`.
Near-duplicates are merged; when full, the weakest and oldest note is dropped.
Only memories that share a meaningful keyword with the current entry are sent.
Users can view, delete and pause memory (`settings/ai_memory_screen.dart`).

## Other AI surfaces
Weekly reflection, journal look-back summaries (saved, not regenerated),
learning "Ask Kai", Friend Support practice conversations (transcripts not
persisted). `learning-resources` function fetches public MedlinePlus/PubMed
metadata only, with no user data.

## Tests
`ai_service`-related suites: `ai_quality_test`, `ai_reliability_test`,
`ai_companion_test`, `ai_journal_experience_test`, `ai_feedback_ui_test`.
