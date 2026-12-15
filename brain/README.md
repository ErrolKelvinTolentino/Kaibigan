# Kaibigan second brain

One place for everything we know about Kaibigan: what it is, how it's built,
why it's built that way, and what's next. Plain Markdown, so it reads fine on
GitHub and opens as a vault in Obsidian (open the `brain/` folder).

## Map

| Folder | What goes here | Start with |
| --- | --- | --- |
| `00-inbox/` | Quick captures: ideas, bugs, questions. Sort them later. | [inbox.md](00-inbox/inbox.md) |
| `10-project/` | The why: vision, audience, status, roadmap, glossary. | [overview.md](10-project/overview.md) |
| `20-architecture/` | The how: app structure, data and sync, AI system. | [app-structure.md](20-architecture/app-structure.md) |
| `30-features/` | One line (or note) per feature, with code and test pointers. | [README.md](30-features/README.md) |
| `40-decisions/` | Decision records: what we chose and why. | [README.md](40-decisions/README.md) |
| `50-devlog/` | Dated log of work sessions and milestones. | [README.md](50-devlog/README.md) |
| `60-backlog/` | Epics, user stories and progress; UX audits. | [epics.md](60-backlog/epics.md) |
| `90-templates/` | Copy these to start a new note. | [decision](90-templates/decision.md), [feature](90-templates/feature.md), [devlog](90-templates/devlog.md) |

Other key docs that already exist elsewhere in the repo are indexed in
[10-project/sources.md](10-project/sources.md).

## How to use it (the short loop)

1. **Capture** anything quickly in `00-inbox/inbox.md`. No formatting needed.
2. **Sort** the inbox now and then: turn items into a feature note, a decision,
   a roadmap item, or delete them.
3. **Log** each work session in `50-devlog/` (a few bullets is plenty).
4. **Decide out loud**: when a choice has trade-offs, write a short ADR so
   future-you (and Claude) don't undo it by accident.

## Conventions

- File names: `kebab-case.md`. Decisions: `NNNN-short-title.md`. Devlog: `YYYY-MM.md`.
- Link with normal Markdown links (`[text](../path.md)`) so links work on GitHub and in Obsidian.
- Point at code by path, e.g. `kaibigan_flutter/lib/core/services/ai_service.dart`.
- Keep notes short. If a note passes a screen or two, split it.
