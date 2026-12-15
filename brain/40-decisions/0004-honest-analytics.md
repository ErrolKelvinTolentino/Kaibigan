# 0004 Honest analytics

- **Status:** Accepted
- **Context:** Earlier analytics invented defaults (e.g. a seven-hour sleep
  default) and could imply that more sessions caused better mental health.
- **Decision:** Last 7 local days vs the 7 before. Missing data stays unknown.
  Comparisons need at least 3 logged days per period. Counts come from saved
  completion records, not clicks. Rule-based observations describe records only.
  Streaks count days with saved wellness activity. Details: `database/MOBILE_INSIGHTS_UPGRADE.md`.
- **Consequences:** Some users see "not enough data yet" more often. That's intended.
