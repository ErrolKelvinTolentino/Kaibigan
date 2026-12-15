# 0005 Lean schema

- **Status:** Accepted (Oct 2026)
- **Context:** Planned features had left tables and columns nothing used.
- **Decision:** The schema matches actual persistence paths. Removed
  `daily_goals`, `routine_configs`, gratitude `water_count`/`growth_stage`, and
  `journal_entries.reflection_seed_stage`. Routine config stays on-device.
- **Consequences:** Nine active tables. New tables need a real reader and writer.
  See `database/README.md`.
