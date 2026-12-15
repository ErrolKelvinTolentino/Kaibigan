# 0006 Don't store practice transcripts or AI responses

- **Status:** Accepted
- **Context:** Practice conversations and AI replies can contain sensitive text.
- **Decision:** Friend Support practice transcripts aren't persisted; only the
  last result (counts, scenario, date) is saved to `learning_progress`. The
  Edge Function doesn't store model responses or log journal text. Results are
  not clinical assessments.
- **Consequences:** Less data for analytics, more privacy. Guest practice stays local.
