# UNKNOWN — Game Design Document
Version: 1.0 | Status: Foundation baseline

## 1. High concept
UNKNOWN is a first-person cooperative psychological horror survival game for 1–4 players on Roblox. A response team enters a sealed underground research facility after communications stop and an anomalous research project is compromised. Players investigate, recover evidence, restore critical systems, avoid a hostile entity, and attempt extraction.

Tagline: **Something was never supposed to wake up.**

## 2. Design pillars
1. Atmospheric horror: lighting, sound, silence, uncertainty, environmental storytelling.
2. Intelligent threat: the entity investigates noise, detects visible players, pursues, loses sight, searches, and returns to patrol.
3. Cooperative survival: players coordinate, share objectives, revive teammates, and manage limited resources.
4. Mystery and discovery: narrative delivered through documents, terminals, recordings, and the environment.

## 3. Target experience
- Platform: Roblox; desktop-first, mobile compatibility reviewed before release.
- Session size: 1–4 players.
- Camera: first person.
- Initial mission target: 15–30 minutes (tune through playtesting).
- Core mode: cooperative campaign mission.
- Solo play: supported, with difficulty/objective tuning to be tested.
- Initial release scope: one facility, one primary monster, one mission, a compact item set, two or three puzzle interactions, one or two ending variations if schedule permits.

## 4. Narrative premise
The UNKNOWN Research Facility was built to study unexplained biological phenomena. A project called PROJECT: ORIGIN was initially considered successful. An incident later triggered an automated lockdown. Staff communications ceased, and the facility was sealed.

Players are sent to investigate a signal and recover research data. The mission gradually reveals that the signal may be connected to the entity inside.

Names and lore are provisional and may change during narrative production.

## 5. Mission loop
1. Briefing and equipment preparation.
2. Infiltration into the facility.
3. Exploration and evidence collection.
4. Resource collection and equipment management.
5. Objective and puzzle completion.
6. Threat encounter and survival.
7. Extraction, mission failure, or team wipe.
8. Debrief and persistent progression update.

## 6. Map layout
- Zone 01 — Security Entrance: onboarding, briefing, initial safe space.
- Zone 02 — Research Wing: documents, terminals, basic item search.
- Zone 03 — Containment Sector: higher threat, monster introduction.
- Zone 04 — Underground Core: mission-critical puzzle and system restoration.
- Zone 05 — Extraction Zone: final objective and escape.

Use gated progression. Do not build all zones at production detail before the vertical slice is validated.

## 7. Player systems
- First-person movement and camera.
- Walk, sprint, crouch, stamina.
- Contextual interaction.
- Three-slot inventory baseline.
- Flashlight and battery.
- Health and downed/dead/spectator states.
- Item pickup and use.
- Document/evidence collection.
- Revive interaction.
- Objective HUD and mission results.

## 8. Item baseline
- Flashlight: illumination.
- Battery: flashlight energy.
- Keycard: access control.
- Medical kit: healing or revive support, subject to balance.
- Fuse: restore power.
- Research document: narrative evidence.

## 9. Entity 01 — primary threat
Working designation: ENTITY-01.

Behavior concept:
- Patrols designated areas.
- Hears player-generated noise.
- Uses field of view and line-of-sight checks.
- Investigates last known stimulus.
- Chases detected players.
- Attacks within validated range and cooldown.
- Searches around the last known player position after losing sight.
- Returns to patrol when search expires.

AI states: Idle, Patrol, Investigate, Detect, Chase, Attack, Search, Return.

The first implementation should use a finite state machine and Roblox navigation tools. Do not use an LLM for real-time enemy decisions.

## 10. Match states
Waiting → Preparing → InProgress → Extraction → Completed.
Failure path: InProgress → Failed.

Player states: Alive, Downed, Dead, Spectating, Escaped.

## 11. Win and loss
Win: required objectives are completed, extraction is enabled, and at least one eligible player extracts.
Loss: all players are dead/unable to continue, or a mission failure condition is reached.
Exact rules must be server-owned and documented per mission.

## 12. Out of scope for first playable release
- Open world.
- Multiple large maps.
- Multiple complex monsters.
- PvP.
- Trading/economy. Exception (developer decision 2026-12-08): lobby coins with an upgrade shop and a Robux starter pack are in scope (`docs/LOBBY.md` §7). Player-to-player trading stays out of scope.
- Procedural map generation.
- LLM-controlled AI.
- Large progression tree.
These may be considered only after the core mission is fun, stable, and performant.

## 13. Success criteria
A group of 1–4 players can complete a full session without critical desynchronization, duplicate item grants, impossible objectives, softlocks, or unrecoverable match states. The monster can patrol, investigate, detect, chase, attack, search, and return. Players understand the objective and can reach a valid ending.
