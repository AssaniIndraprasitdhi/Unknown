# UNKNOWN — Project Foundation v1.0

Roblox multiplayer psychological horror / survival game.

## Approved configuration
- Players: 1–4 per session
- Camera: First Person
- Setting: Secret underground research facility
- Complexity: Medium
- Goal: Full game
- Team: Solo developer assisted by Claude
- Stack: Blender, Roblox Studio, VS Code, Rojo, Luau, Git

## Documents
- `docs/GDD.md` — Game Design Document
- `docs/TECHNICAL_DESIGN.md` — Technical design and networking
- `docs/ARCHITECTURE.md` — Project structure and module boundaries
- `docs/ASSET_GUIDELINES.md` — Blender and Roblox asset standards
- `docs/DEVELOPMENT_TASKS.md` — Milestones, backlog, and acceptance criteria
- `docs/CLAUDE_WORKFLOW.md` — Claude operating instructions

Also: `CLAUDE.md` (Claude session instructions), `assets/ASSET_REGISTRY.md` (imported asset log).

## Setup
1. Install Rokit (https://github.com/rojo-rbx/rokit — follow its current Windows instructions).
2. In the repo root:
   ```
   rokit install
   rojo plugin install
   ```
3. Install the VS Code extensions recommended in `.vscode/extensions.json`.
4. Game place: `rojo serve`. Lobby place: `lune run tools/scene/build` (generates the hall into `build/`; repeat after changing `tools/scene`), then `rojo serve lobby.project.json --port 34873`. Open each place file in Studio and connect the Rojo plugin to its port. In a new Lobby place, delete the template `Baseplate` and `SpawnLocation` (see `docs/LOBBY.md` §6.1).
5. Checks: see `docs/TECHNICAL_DESIGN.md` §10 "Running checks" (format, lint, unit tests, build, type check).

## Project principles
1. Build a playable vertical slice early.
2. Keep the server authoritative for consequential gameplay.
3. Work in small, testable modules.
4. Treat Blender source files as source assets; Roblox imports are integration outputs.
5. Do not mark tasks complete without Studio testing.
6. Keep scope controlled: one map, one primary monster, one mission loop for the first release.

## Initial definition of success
A 1–4 player session can start, explore a research facility, collect a key item, complete an objective, encounter the monster, and reach extraction or fail cleanly.
