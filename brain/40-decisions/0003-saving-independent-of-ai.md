# 0003 Saving is independent of AI

- **Status:** Accepted
- **Context:** AI calls fail, time out, or get rate limited. Losing a journal
  entry because of that would break trust.
- **Decision:** Save first, then optionally ask the companion. AI failures show
  a retry, never block or roll back the save. Saved look-back summaries reopen
  without a new AI request; editing the entry invalidates the old summary.
- **Consequences:** Any new AI feature needs a no-AI path that still works.
