# 0002 Offline mode is a choice

- **Status:** Accepted
- **Context:** A wellbeing journal shouldn't stop working when the backend is
  paused, the network is down, or someone doesn't want an account.
- **Decision:** Offer an explicit offline mode. Records are stored locally in
  the same shape as Supabase rows under a `guest` scope. The cost (no sync, no
  backup, no second device) is stated where the person chooses it. Import to an
  account later is explicit and bound to the first successful sign-in.
- **Consequences:** Every model keeps `toMap`/`fromMap` compatible with its table.
  Guest and account data must never read each other.
