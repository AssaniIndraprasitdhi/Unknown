# UNKNOWN — Technical Design Document
Version: 1.0 | Status: Foundation baseline

## 1. Technology stack
- Roblox Studio and Roblox Engine.
- Luau with strict typing where practical.
- VS Code for source editing.
- Rojo for filesystem-to-Studio synchronization.
- Git for version control.
- Blender for modeling, UVs, materials, rigging, and animation.
- StyLua and Selene may be used for formatting and static analysis.
- Rokit may be used to pin/manage tool versions.

Verify current tool installation instructions and version compatibility before setup.

## 2. Architecture principles
- Modular architecture with clear ownership.
- Server-authoritative consequential gameplay.
- Client handles input, camera, UI, local presentation, and requests.
- Shared modules contain safe shared types, constants, and pure utilities.
- Server validates all client requests.
- Configuration-driven values; avoid scattering balance constants.
- Event-driven communication where appropriate.
- Avoid unnecessary abstraction and enterprise-scale complexity.
- No monolithic scripts.

## 3. Client/server responsibilities
Client:
- Input and camera.
- Local UI and HUD.
- Local visual/audio feedback.
- Interaction targeting and request initiation.
- Non-authoritative presentation.

Server:
- Match state and player state.
- Inventory ownership and item grants.
- Objective completion.
- Door/keycard authorization.
- Health, damage, downed and revive rules.
- Monster AI and attack decisions.
- Extraction and mission results.
- Persistent progression writes.

## 4. Networking contract
Every RemoteEvent/RemoteFunction must have:
- A documented name and direction.
- A documented payload schema.
- Server-side type and range validation.
- Ownership and distance checks where applicable.
- State and permission checks.
- Rate limiting/cooldowns.
- Safe failure behavior.
- No client-supplied claims of success.

Initial remote candidates:
- RequestInteraction (Client → Server)
- RequestItemPickup (Client → Server)
- RequestUseItem (Client → Server)
- RequestFlashlightState (Client → Server, if server needs state)
- ObjectiveUpdated (Server → Client)
- MatchStateChanged (Server → Client)
- PlayerStateChanged (Server → Client)
- MonsterPresentationChanged (Server → Client)

Prefer server-to-client presentation events over replicating high-frequency internal AI details. Do not send unnecessary data.

## 5. Interaction validation
For every interaction request, validate:
1. Player character exists and is alive/eligible.
2. Target exists and is tagged/registered as interactable.
3. Target is within allowed distance.
4. Optional line-of-sight requirement passes.
5. Target state allows interaction.
6. Required item/objective conditions pass.
7. Request is not rate-limited.
8. Server applies the state change exactly once.

## 6. Monster AI
Use a server-owned finite state machine:
Idle → Patrol → Investigate → Detect → Chase → Attack → Search → Return.

Separate modules/responsibilities:
- Perception: distance, field of view, line of sight, noise stimuli.
- Navigation: path computation and movement.
- State machine: transition rules and state lifecycle.
- Combat: attack range, cooldown, damage and target eligibility.
- Tuning config: speeds, ranges, timeouts and update intervals.

Use bounded update rates and avoid recalculating paths every frame. Handle blocked paths, invalid targets, player death/respawn, and navigation failure.

## 7. Match and player state
Match states: Waiting, Preparing, InProgress, Extraction, Completed, Failed.
Player states: Alive, Downed, Dead, Spectating, Escaped.

Transitions must be explicit and validated by server-owned services. Define what happens when the host/player leaves, a player disconnects, or the last eligible player is eliminated.

## 8. Persistence
Persist only durable player progression/settings/statistics. Do not write transient movement, monster state, or every interaction to persistent storage.

Suggested schema:
- SchemaVersion
- Settings
- Progression.UnlockedEvidence
- Progression.CompletedMissions
- Statistics.MatchesPlayed
- Statistics.MatchesWon
- Statistics.TotalEscapes
- Unlockables

Requirements:
- Schema versioning and migration strategy.
- Safe defaults for new players.
- Retry/backoff for transient failures.
- Avoid duplicate concurrent writes.
- Handle shutdown and save failures.
- Never assume a write succeeded until confirmed.

## 9. Performance
- Profile in Studio and real client/server tests.
- Use Workspace streaming where suitable for map size and content.
- Use modular environment pieces and sensible collision.
- Limit dynamic lights/shadows and expensive transparent effects.
- Bound AI perception/path updates.
- Avoid per-frame server loops when event-driven or lower-frequency updates work.
- Minimize remote traffic and replicated state.
- Test on target device classes, not only the developer machine.

## 10. Testing
Unit tests: state transitions, inventory rules, objective prerequisites, validation utilities.
Integration tests: pickup → inventory → objective; keycard → door; monster detect → chase → attack; downed → revive; extraction → result.
Multiplayer tests: 1, 2, and 4 players; simultaneous pickup; disconnect during puzzle; reconnect; player death during extraction.
Security tests: spoofed target, invalid item ID, out-of-range request, request spam, repeated completion request.

## 11. Error handling and observability
Use consistent structured log prefixes by system. Log unexpected failures and rejected invalid requests with enough context for debugging, but avoid flooding logs or exposing sensitive internals to clients. Add development-only diagnostics for AI state, match state, and objective progression.

## 12. Definition of Done
A system is done only when requirements are met, tests pass, Studio behavior is verified, security and performance are reviewed, documentation is updated, and the change is committed.
