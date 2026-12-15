# 0001 Gemini first, Groq fallback

- **Status:** Accepted
- **Context:** The companion needs to answer reliably on a student budget, and
  any key compiled into a Flutter build (especially web) can be extracted.
- **Decision:** Try Gemini first, fall back to Groq. Debug builds may use direct
  keys for demos; profile/release builds always go through the authenticated
  `kaibigan-ai` Edge Function, where the keys live as Supabase secrets.
- **Consequences:** Demo keys must be rotated before publishing. The function
  owns rate limiting (best-effort, per instance) and must not log journal text.
