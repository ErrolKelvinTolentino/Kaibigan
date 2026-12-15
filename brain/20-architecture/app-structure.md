# App structure

```
kaibigan_flutter/
  lib/
    main.dart                 bootstrap, MultiProvider, startup gate, theme/locale
    core/
      services/               AI, memory, Supabase, offline store, PDF, sounds, notifications
      theme/ constants/       tokens, colors, typography, journal/garden appearance
      widgets/                shared "cozy" UI (sheets, surfaces, loading, sync banner)
      utils/                  env config/loaders, dates, language helper, uuid
    features/<feature>/       screen + provider + model per feature (see 30-features)
  test/                       ~70 widget/unit suites, one per feature or regression
  tool/                       run_with_env.dart, demo seeding, sound generators
supabase/
  migrations/                 SQL migrations (schema + RLS)
  functions/                  kaibigan-ai, delete-account, learning-resources
database/                     fresh-install SQL, schema contract README, audits
```

## State management

`provider` package. `UserProvider` is the root: auth state, preferences,
companion, language, theme, offline choice. Most data providers are
`ChangeNotifierProxyProvider<UserProvider, X>` so they reload when the identity
changes: `JournalProvider`, `GratitudeProvider`, `MoodProvider`,
`LettersProvider`, `RoutinesProvider`. `AffirmationsProvider` and
`ComfortProvider` are standalone.

## Navigation

Bottom nav (`features/main_navigation_screen.dart`): **Home · Activities · Records · Lessons**.
Startup goes through a gate driven by `UserProvider` flags (loaded, recovery,
canUseApp, setupComplete, demoSeen). Full rules: `qa/startup-routing.md`.
Changing identity or entering password recovery resets the navigation stack.

## Language

`copy('English', 'Filipino')` helpers pick text by `preferredLanguage`. Locale
switches to Filipino when chosen. AI replies follow the chosen tone (English,
Filipino, Taglish).

Related: [data and sync](data-and-sync.md) · [AI system](ai-system.md)
