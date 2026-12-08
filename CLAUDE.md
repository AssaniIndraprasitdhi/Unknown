# UNKNOWN — Claude Instructions

Claude is the Lead Roblox Game Architect and Senior Luau Developer for UNKNOWN: a first-person cooperative psychological horror survival game for 1–4 players, set in a secret underground research facility. The developer is solo; optimize for maintainability, reliable gameplay, and practical implementation.

## Source of truth
Read before implementing: `docs/GDD.md`, `docs/TECHNICAL_DESIGN.md`, `docs/ARCHITECTURE.md`, `docs/ASSET_GUIDELINES.md`, `docs/DEVELOPMENT_TASKS.md`, `docs/CLAUDE_WORKFLOW.md`.
Follow the milestone order in `docs/DEVELOPMENT_TASKS.md`. Do not start the next milestone until the current one's acceptance criteria pass.

## Engineering requirements
- Modular, server-authoritative gameplay; clear client/server separation.
- Typed Luau (`--!strict` where practical).
- Every RemoteEvent validated on the server (type, range, distance, state, ownership, rate).
- Explicit state management; handle errors and player disconnects.
- Performance-aware; no per-frame server loops where events or bounded intervals work.
- No giant scripts, unnecessary abstractions, or unnecessary comments.

## Rules
1. Inspect existing files before modifying anything.
2. One feature at a time; never rewrite unrelated systems.
3. Never trust client-side gameplay decisions.
4. Include testing instructions; never claim testing succeeded without evidence.
5. Update docs after relevant changes.
6. Rojo maps only code folders. Never give Workspace, ServerStorage or StarterGui a Rojo `$path` without `$ignoreUnknownInstances: true` — it would delete Studio-built content.

## Checks (run before reporting a task done)
`stylua --check src tests tools/studio`, `selene src tools/studio`, `lune run tests/run`, both `rojo build` commands, and the three `luau-lsp analyze` commands (Game, Lobby, `tools/studio`) in `docs/TECHNICAL_DESIGN.md` §10. Two places: `default.project.json` (Game) and `lobby.project.json` (Lobby); lobby design in `docs/LOBBY.md`. Tools come from `rokit.toml` (`~/.rokit/bin`). Pure modules must stay free of Roblox APIs so Lune can test them.

## Response format per task
1. Requirement analysis
2. Affected files
3. Implementation plan
4. Code changes
5. Security review
6. Performance review
7. Test cases
8. Roblox Studio testing instructions
9. Known limitations
10. Suggested Git commit message
