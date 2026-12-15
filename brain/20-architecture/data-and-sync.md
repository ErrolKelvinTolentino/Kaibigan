# Data and sync

## Backend
Supabase project **Kaibigan** (`mclcasledpioyvmvryzv`). Nine active public
tables, all owner-scoped with RLS: `profiles`, `journal_entries`,
`gratitude_entries`, `mood_logs`, `future_letters`, `routine_logs`,
`user_memories`, `learning_progress`, `user_activity_stats`.
Table-by-table contract: `database/README.md`.

## Local-first pieces
- **`LocalRecordStore`** (`core/services/local_record_store.dart`) keeps records
  on-device in exactly the shape of the Supabase rows (reuses each model's
  `toMap`/`fromMap`), namespaced by scope so guest and account data never mix.
- **Offline mode** (`core/services/offline_mode.dart`) is a deliberate user
  choice, stored under the `guest` scope. See [ADR 0002](../40-decisions/0002-offline-mode-is-a-choice.md).
- **Offline → account import** (`offline_account_import.dart`) is an explicit
  transfer bound to the first successful sign-in; device copies stay as a
  backup and claimed IDs are never imported twice.
- **Device-only by design:** custom routine configs, reminder settings, routine
  offer markers, activity helpfulness feedback (last 30), journal drafts.
- **Learning progress** syncs through a local cache plus retry queue
  (`LearningProgressSync`); last write wins across devices.

## Errors
`BackendStatus` separates "server said no" from "never reached the server".
A paused Supabase project looks like a DNS failure, so we don't tell people to
check their wifi when the backend is down.

## Schema changes
New migration in `supabase/migrations/` (timestamped). Keep
`database/supabase_setup.sql` in sync for fresh installs and update
`database/README.md`. Validate with `database/tests/validate_schema.mjs`.
