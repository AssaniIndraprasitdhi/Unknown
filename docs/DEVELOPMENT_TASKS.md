# UNKNOWN — Development Tasks and Milestones
Version: 1.1 | Status: M0–M1 implemented; Lobby (L) in progress — see Progress

## Schedule assumption
A 24–32 week initial planning window for a solo developer. This is a planning estimate, not a guarantee. Re-estimate after the first vertical slice.

## Progress (updated 2026-12-10)
| Milestone | State |
|---|---|
| M0 Foundation | 8 / 10 done. Open: M0-03 (install VS Code extensions), M0-07 (Rojo sync check in Studio). |
| M1 Core Framework | 3 / 10 done (M1-03, M1-05, M1-10). The other 7 are implemented, pure parts unit-tested; they still need a Studio check in the Game place. |
| L Lobby | L-01, L-02, L-03, L-06 implemented. The Lobby place runs in a Studio local server test (2026-12-09: bootstrap `Ready` on server and client, 5 lifts registered, lift join/leave). Not yet play-verified: the create-room flow, room UI and the dark hall. L-04, L-05, L-07–L-11 not started. |
| M2–M9 | Not started. |

Checks on 2026-12-10: `stylua`, `selene`, 57 / 57 unit tests, scene build, both `rojo build`s and both `luau-lsp analyze` runs pass.
Next: play-verify the Lobby room flow (1, 2 and 4 players), then L-04/L-05 (needs published places) or M2.

## M0 — Project Foundation
- [x] M0-01 Create Git repository.
- [x] M0-02 Create repository folder structure.
- [ ] M0-03 Install/configure VS Code. (workspace settings and recommended extensions added in `.vscode/`; install extensions)
- [x] M0-04 Install Roblox Studio.
- [x] M0-05 Install Rojo and Studio plugin. (Rojo 7.7.1 via Rokit; `RojoManagedPlugin.rbxm` installed)
- [x] M0-06 Install/pin tool versions with Rokit if adopted. (Rokit 1.2.0; rojo 7.7.1, StyLua 2.6.0, selene 0.33.0)
- [ ] M0-07 Verify Rojo sync with a test ModuleScript. (`Shared/RojoSyncCheck.lua` created; Studio verification pending)
- [x] M0-08 Create project mapping. (`rojo build` succeeds)
- [x] M0-09 Commit foundation documents.
- [x] M0-10 Create Blender asset folders and naming template. (`assets/ASSET_REGISTRY.md`)

Acceptance: a clean project opens in Studio, Rojo syncs a test script, Git tracks the project, and documentation is committed.

## M1 — Core Framework
- [ ] M1-01 Server bootstrap. (implemented; Studio verification pending)
- [ ] M1-02 Client bootstrap. (implemented; Studio verification pending)
- [x] M1-03 Shared config and types. (`Shared/GameState`, `Shared/Attributes`, `Config/MatchConfig`; type check passes)
- [ ] M1-04 Remote registry. (implemented; Studio verification pending)
- [x] M1-05 Logging utility. (`Shared/Logger`)
- [ ] M1-06 Player lifecycle. (implemented; Studio verification pending)
- [ ] M1-07 Match state machine. (transition tables unit-tested; Studio verification pending)
- [ ] M1-08 Remote validation utility. (validators/rate limiter unit-tested; Studio verification pending)
- [ ] M1-09 Error handling. (implemented; Studio verification pending)
- [x] M1-10 Initial tests. (Lune: 57 unit tests in 8 specs, passing on 2026-12-10)

Acceptance: server and client initialize predictably; match/player state transitions are validated; invalid remote requests are rejected safely.

## L — Lobby (prioritised by developer before M2, 2026-12-08; design in `docs/LOBBY.md`)
- [ ] L-01 Two-place project (Lobby + Game), shared bootstrap with per-place `LoadOrder`. (implemented; both places build and type-check; Lobby place verified in a Studio local server test on 2026-12-09 — server and client bootstrap `Ready`; Game place verification pending)
- [ ] L-02 PartyService: lift zones, join/leave, countdown, friends-only, simulated launch. (implemented; `PartyRules` unit-tested; Studio verification pending)
- [ ] L-03 Lobby client: lift displays, party HUD, mission briefing, notices. (implemented; 2026-12-09: create-room flow — `Creating` lift state, `RequestCreateRoom`/`RequestStartNow`, minimal dark `RoomPanel` + `LobbyTheme` with amber accents; UI layout checked in a Studio edit-mode preview; Studio play verification pending)
- [ ] L-04 Real launch: publish places, set `PlaceConfig`, ReserveServer + MemoryStore manifest + TeleportAsync with retries.
- [ ] L-05 Game place admission: manifest-based admission, arrival timeout, return-to-lobby after results.
- [ ] L-06 Lobby scene: indoor facility intake hall with five lifts, lighting, ambience; stations for the meta systems. (Revised 2026-12-08 from a surface base camp; look revised 2026-12-09 to a dark minimal hall with amber neon (after a white variant) and lift counters, with 4 × 4 floor tiles and ceiling panels; 2026-12-10: recessed ceiling light panels, warmer Ambient 0.4, amber light in front of each lift; lifts, signs, table, screens and desk resized to character scale (room size unchanged). Implemented: generator `tools/scene/LobbyHall.luau` + `Kit.luau` synced to `Workspace.LobbyHall`, Lighting in `lobby.project.json`, `AmbienceController`, lift counter in `LiftDisplayController`, Blender preview; hall unit-tested; sound IDs not chosen yet; Studio verification pending)
- [ ] L-07 Player data: DataStore profile per player with schema version, session lock, retries, autosave, save on leave and shutdown.
- [ ] L-08 Leaderboard: per-player stats and top list on `Leaderboard.Screen`.
- [ ] L-09 Evidence Archive: server-recorded recovered evidence shown at `EvidenceArchive.Screen`.
- [ ] L-10 Coins + upgrade shop at `Requisitions`. Needs an approved economy design first (`docs/LOBBY.md` §7).
- [ ] L-11 Starter pack (Robux Developer Product, idempotent `ProcessReceipt`). Needs a published experience and an approved pack.

Acceptance: 1–4 players can form a party in a lift, see the countdown and briefing, and arrive together in a reserved Game server that admits only them; leaving, dying, disconnecting, full lifts, friends-only lifts and teleport failures are handled without stuck lifts. Meta (L-07–L-11): player data survives rejoin and server shutdown without loss or duplication; rewards and purchases are granted only by the server, once.

Out of M5 scope now covered here: M5-01 Lobby flow, M5-02 Party/session management.

## M2 — Player Systems
- [ ] M2-01 First-person controller.
- [ ] M2-02 Camera controller.
- [ ] M2-03 Sprint.
- [ ] M2-04 Crouch.
- [ ] M2-05 Stamina.
- [ ] M2-06 Interaction targeting.
- [ ] M2-07 Server-validated interaction.
- [ ] M2-08 Inventory.
- [ ] M2-09 Item pickup.
- [ ] M2-10 Flashlight and battery.
- [ ] M2-11 Health and damage.
- [ ] M2-12 Basic HUD.

Acceptance: movement and interactions work in Studio; item grants and consequential states are server-owned.

## M3 — Gameplay Systems
- [ ] M3-01 Objective framework.
- [ ] M3-02 Objective dependency/sequence rules.
- [ ] M3-03 Door and keycard system.
- [ ] M3-04 Fuse puzzle.
- [ ] M3-05 Terminal puzzle.
- [ ] M3-06 Evidence/document collection.
- [ ] M3-07 Extraction trigger.
- [ ] M3-08 Mission result flow.

Acceptance: a test mission can be completed from entry to extraction without a manual Studio intervention.

## M4 — Monster AI
- [ ] M4-01 Monster blockout rig.
- [ ] M4-02 Animation state setup.
- [ ] M4-03 Finite state machine.
- [ ] M4-04 Patrol.
- [ ] M4-05 Noise stimulus.
- [ ] M4-06 Field-of-view detection.
- [ ] M4-07 Line-of-sight checks.
- [ ] M4-08 Investigate.
- [ ] M4-09 Chase and path recovery.
- [ ] M4-10 Attack and cooldown.
- [ ] M4-11 Search last known location.
- [ ] M4-12 Return to patrol.
- [ ] M4-13 AI debug and performance tests.

Acceptance: the monster transitions correctly, recovers from blocked paths, handles target disconnect/death, and does not run expensive unbounded loops.

## M5 — Multiplayer
- [ ] M5-01 Lobby flow.
- [ ] M5-02 Party/session management.
- [ ] M5-03 Match start and end.
- [ ] M5-04 Shared objective state.
- [ ] M5-05 Simultaneous item pickup protection.
- [ ] M5-06 Player downed state.
- [ ] M5-07 Revive.
- [ ] M5-08 Spectator.
- [ ] M5-09 Disconnect handling.
- [ ] M5-10 1/2/4-player playtests.

Acceptance: no duplicate grants, impossible objective states, or unrecoverable match state during test scenarios.

## M6 — Art Production
- [ ] M6-01 Modular environment kit.
- [ ] M6-02 Research furniture.
- [ ] M6-03 Interactive prop set.
- [ ] M6-04 Player first-person hands/arms if required.
- [ ] M6-05 Entity 01 final model.
- [ ] M6-06 Monster rig and animations.
- [ ] M6-07 Materials and texture atlas/reuse plan.
- [ ] M6-08 Import and performance validation.

Acceptance: asset library follows naming, scale, collision, material, and performance standards.

## M7 — Level and Narrative
- [ ] M7-01 Graybox all five zones.
- [ ] M7-02 Validate navigation and sightlines.
- [ ] M7-03 Add gated progression.
- [ ] M7-04 Add environmental storytelling.
- [ ] M7-05 Add documents and recordings.
- [ ] M7-06 Add lighting and atmosphere.
- [ ] M7-07 Add mission pacing and encounter tuning.

Acceptance: players can navigate the map, understand objectives, and complete the mission with readable progression.

## M8 — Polish and QA
- [ ] M8-01 Audio mix and spatial sound.
- [ ] M8-02 UI/UX polish.
- [ ] M8-03 Accessibility/readability review.
- [ ] M8-04 Server/client profiling.
- [ ] M8-05 Memory and asset profiling.
- [ ] M8-06 Exploit/security testing.
- [ ] M8-07 Mobile compatibility review.
- [ ] M8-08 Regression testing.

Acceptance: no known release-blocking defects; performance is measured on representative devices.

## M9 — Release
- [ ] M9-01 Game icon and thumbnails.
- [ ] M9-02 Store description and onboarding.
- [ ] M9-03 Privacy and platform settings.
- [ ] M9-04 Asset/audio rights review.
- [ ] M9-05 Closed playtest.
- [ ] M9-06 Release candidate.
- [ ] M9-07 Public release.
- [ ] M9-08 Feedback and hotfix plan.

Acceptance: release checklist is complete, session flow is stable, and a rollback/hotfix plan exists.

## Cross-cutting test matrix
Test at 1, 2, and 4 players:
- Movement and camera.
- Interaction and pickup.
- Simultaneous pickup race.
- Inventory ownership.
- Objective synchronization.
- Puzzle synchronization.
- Monster target selection.
- Death/downed/revive.
- Disconnect during an objective.
- Extraction and results.
- Invalid/spammed remote requests.

## Priority rules
P0: blockers, exploits, data loss, softlocks, broken session flow.
P1: core gameplay defects and multiplayer desync.
P2: visual/audio polish and secondary features.
P3: optional content and post-launch ideas.
