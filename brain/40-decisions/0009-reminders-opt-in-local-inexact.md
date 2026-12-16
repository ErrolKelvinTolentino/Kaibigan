# 0009 Reminders are opt-in, local, and a little inexact

- **Status:** Accepted
- **Date:** 2026-12-16
- **Context:** Routine settings let people pick a time, but nothing ever rang (audit row 3). Epic E4 makes reminders real for a mental-wellness app, where a pushy notification can feel like pressure.
- **Options:**
  1. Local notifications scheduled on the phone (`flutter_local_notifications` + `timezone`).
  2. Server push (Firebase Cloud Messaging).
  3. Exact alarms on Android.
- **Decision:** Option 1, with inexact Android scheduling (`inexactAllowWhileIdle`). Everything starts off. Permission is asked only when someone turns a reminder on, after a short "why". Choices are saved per identity on the device, like the trusted contact. Anything inside quiet hours doesn't ring. The copy never mentions streaks or missed days.
- **Consequences:** Works offline and needs no server or extra Android permission beyond notifications and boot restore. A reminder may arrive a few minutes late, which is fine for a gentle nudge. The web build can't ring, so the screen says so and the switches stay off. The device's time zone comes from `flutter_timezone` (falls back to a zone with the same UTC offset). Code: `features/reminders/`, `core/services/notification_service.dart`.
