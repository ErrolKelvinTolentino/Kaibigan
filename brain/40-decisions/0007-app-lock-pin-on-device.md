# 0007 App lock is a PIN kept on the device; forgetting it costs local data

- **Status:** Accepted
- **Date:** 2026-12-15
- **Context:** Journals hold the most private things people write, and phones in the Philippines are often shared. The app needed an optional lock (epic E3-2) that works offline and without an account.
- **Options:**
  1. PIN stored on the device (salted, stretched SHA-256 in the platform keystore).
  2. Rely on the phone's own screen lock only.
  3. Store the PIN on the account so it can be recovered by email.
- **Decision:** Option 1. The lock is per device, off by default, and asks again after 0, 1 (default) or 5 minutes away. Wrong guesses pause for 30 s, then 60 s, and so on (capped at 15 min) after 5 free tries. If the PIN is forgotten:
  - **With an account:** sign out, which removes the lock. The data lives on the account.
  - **Without an account:** the only reset is erasing what Kaibigan keeps on the device. It takes two taps and says plainly that it can't be undone.
- **Consequences:** Offline users can lose their entries by resetting, so the settings screen and the forgot-PIN panel both say so up front. Fingerprint and face unlock are a follow-up (E3-6): they need `local_auth`, `FlutterFragmentActivity` and an iOS Face ID usage string, all of which have to be checked on a real phone. Code: `core/services/app_lock_service.dart`, `features/app_lock/`.
