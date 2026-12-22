# Sunstead

A compact island builder where sunlight is the score. Every building throws a real shadow,
every building wants its own share of sun or shade over one day, and the sun sinks as the
season turns. Steam (Windows, Linux, Steam Deck), single player.

Godot 4.7.2 (standard build), GDScript only, statically typed. Started from the shared
Godot game template.

## Documents

- [docs/gdd.md](docs/gdd.md) - game design
- [docs/architecture.md](docs/architecture.md) - code structure, save, determinism, budgets
- [docs/art-bible.md](docs/art-bible.md) - look and sound
- [docs/plan.md](docs/plan.md) - milestones to 1.0
- [docs/testing.md](docs/testing.md) - tests, autoplay, bot, bench
- [docs/decision.md](docs/decision.md), [docs/research.md](docs/research.md) - why this game
- [docs/steam-integration.md](docs/steam-integration.md), [docs/release.md](docs/release.md)

## Commands (Windows, from the repository root)

```
tools\lint.cmd                  format, lint, type check, layer rules
tools\run_tests.cmd --headless  all tests
tools\coverage_report.cmd       every non-view class is named in a test
tools\autoplay.cmd [WxH]        scripted playtest with screenshots in out\autoplay
tools\bot.cmd                   bot plays the island
tools\bench.cmd                 frame time bench
tools\export.cmd [demo]         release builds in build\
tools\fetch_godotsteam.cmd      download the GodotSteam binaries (once per clone)
```

## License

Copyright (c) 2026 Adruvo. All rights reserved. Fonts are under the SIL Open Font License
(license files next to them in `assets/fonts`).
