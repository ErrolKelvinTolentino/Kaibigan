# Roadmap

## Now: release readiness
From the release checklist in `kaibigan_flutter/README.md`:
- [ ] Add production web URL and `com.kaibigan.app://auth-callback` to Supabase Auth redirect allow-list
- [ ] Deploy `kaibigan-ai` and `delete-account` Edge Functions; set AI secrets
- [ ] Set up `android/key.properties` with the private upload keystore
- [ ] Build release with public client values only (no AI keys in define files)
- [ ] Publish a hosted privacy policy
- [ ] Store data-safety/privacy declarations; verify account deletion in production
- [ ] Rotate any demo Gemini/Groq keys that were compiled into demo builds

## Next
- P0 epics E1–E3 and P1 epics E4–E5 are done (23 / 42 stories). Next in the [backlog](../60-backlog/epics.md): E3-6 biometrics, E6 first run, E7 honest check-ins.
- Ideas get promoted here from the [inbox](../00-inbox/inbox.md).

## Later / maybe
- (empty)

## Done
See the [devlog](../50-devlog/README.md).
