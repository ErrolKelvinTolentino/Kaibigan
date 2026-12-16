# Decisions (ADRs)

Short records of choices with trade-offs. Copy [the template](../90-templates/decision.md),
number it next in line, and add it below. Don't edit old decisions to reverse
them; write a new one that supersedes it.

| # | Decision | Status |
| --- | --- | --- |
| [0001](0001-gemini-first-groq-fallback.md) | Gemini first, Groq fallback, keys only server-side in release | Accepted |
| [0002](0002-offline-mode-is-a-choice.md) | Offline mode is a deliberate user choice, not silent degradation | Accepted |
| [0003](0003-saving-independent-of-ai.md) | Journal saving never depends on AI | Accepted |
| [0004](0004-honest-analytics.md) | Analytics keep missing data unknown and avoid causal claims | Accepted |
| [0005](0005-lean-schema.md) | Schema follows real persistence paths; unused tables removed | Accepted |
| [0006](0006-no-practice-transcripts.md) | Practice transcripts and AI responses aren't stored | Accepted |
| [0007](0007-app-lock-pin-on-device.md) | App lock is a PIN on the device; forgetting it without an account erases local data | Accepted |
| [0008](0008-quick-check-in-leaves-levels-unknown.md) | A one-tap check-in saves only the mood; stress, energy, sleep, anxiety stay unknown | Accepted |
| [0009](0009-reminders-opt-in-local-inexact.md) | Reminders are opt-in, local to the phone, and inexact; quiet hours win | Accepted |
