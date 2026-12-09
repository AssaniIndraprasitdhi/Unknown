# UNKNOWN — Lobby Design
Version: 1.1 | Status: Approved by developer 2026-12-08; revised the same day (indoor hall, five lifts, meta systems) | Milestone: L (prioritised before M2)

## 1. Decisions
| Topic | Decision |
|---|---|
| Architecture | Separate **Lobby place** (start place) and **Game place** in one experience. Parties teleport to a reserved Game server. |
| Grouping | Physical **party lifts**: walk in to join (1–4), countdown, descend. **Five lifts**, `Lift A`–`Lift E`. |
| Private play | Party leader can set the lift to **friends only** (friends of the leader may join). |
| Briefing | Mission briefing panel shown to party members while the lift fills. |
| Setting | **Intake hall inside the facility** (sector B1): sealed surface blast door behind the spawn, five caged descent lifts along the far wall, holographic briefing console in the centre. The layout pattern comes from a reference lobby the developer supplied; no art, icons or text are taken from it. |
| Meta | Leaderboard of player stats, Evidence Archive, coins + upgrade shop, Robux starter pack (§7). Built after the hall, one system at a time. |
| Camera | Third person in the lobby; first person in the Game place. |

## 2. Flow
1. Player joins the Lobby place and spawns in the intake hall, facing the lifts.
2. Walking into a lift's `Zone` joins its party (server-detected). The first member becomes leader and starts a 20 s countdown; a full party shortens it to 5 s.
3. Walking out, pressing **Leave**, dying or disconnecting removes the player. An empty lift returns to `Idle`.
4. At zero the lift locks (`Launching`); joins/leaves are refused.
5. L-04: the server reserves a Game server, stores the party manifest in MemoryStore keyed by the reserved server's `PrivateServerId`, and teleports the party. Until then the launch is **simulated** (Studio, or `PlaceConfig.GAME_PLACE_ID == 0`): members are moved to the lift exit and notified.
6. L-05: the Game server reads the manifest, admits only listed players, starts when all arrive (or after a timeout), and teleports everyone back to the Lobby after results.

## 3. Lift state
`Idle → Filling → Launching → Idle`, `Filling → Idle` (everyone left). Table in `PartyService/PartyRules.LIFT_TRANSITIONS`.

## 4. Lift model contract (Workspace)
- A `Model` tagged `PartyLift`, unique `Name` (shown to players).
- Child `BasePart` **`Zone`**: boarding volume (invisible, `CanCollide`/`CanQuery`/`CanTouch` off).
- Child `BasePart` **`Exit`**: where removed/rejected players are placed.
- Optional attribute `Capacity` (1–4, default 4).
- Server-written attributes (read-only for clients): `LiftState`, `LiftMembers` (comma-separated UserIds, leader first), `LiftCapacity`, `LiftLaunchAt` (server time), `LiftFriendsOnly`, `LiftLeader`.
- Player attribute `PartyLift` = lift name while in a party.
- `tools/scene/LobbyHall.luau` builds the five hall lifts to this contract. `tests/unit/LobbyHall.spec.luau` checks it: tag, unique names, `Zone`/`Exit`, `Capacity`, zone collision flags, exits and spawn outside every zone.

## 5. Security
- Membership is decided by the server from character positions (4 Hz zone scan); clients never claim to join.
- `RequestLeaveParty` and `RequestSetFriendsOnly` are validated (type, rate limit, membership, leader-only, state).
- Friends-only is checked with `Player:IsFriendsWithAsync` against the current leader at join time.
- The party manifest will never travel through client-modifiable `TeleportData` (L-04).

## 6. Scene direction (L-06)
A cold, worn underground intake hall on the night shift: fluorescent ceiling panels with shadows, amber hazard framing on every lift bay, red alarm beacons, light haze. Players spawn in front of the sealed `SURFACE ACCESS` blast door and face the lifts (+Z). Feature stations stand where players will look for them; as seen from the spawn: the Leaderboard screen on the left wall (+X), the Evidence Archive terminal on the right wall (−X) and the Requisitions counter in a room in the right-hand corner by the spawn. Until their systems exist, the screens show placeholder text (`ACCESS RESTRICTED`, `AWAITING DATA LINK`, `OFF DUTY`).

### 6.1 Pipeline (implemented)
| Step | Tool | Output |
|---|---|---|
| Generate | `lune run tools/scene/build` (layout in `tools/scene/LobbyHall.luau`) | `build/LobbyHall.rbxm`, `build/lobby_hall.json` |
| Sync | `lobby.project.json`: `Workspace.LobbyHall` ← `build/LobbyHall.rbxm`; `Lighting` properties, `Atmosphere`, `ColorCorrection`, `Bloom` | Lobby place via `rojo serve lobby.project.json --port 34873`, or `rojo build lobby.project.json -o build/Lobby.rbxl` |
| Ambience | `AmbienceController` (client) + `Config/AmbienceConfig` | Optional ambient loop; positional signal loop on the `SignalSource`-tagged radio |
| Concept preview | `tools/blender/lobby_preview.py` (headless Blender, `-- . [--quick] [--shot=N]`), reads `build/lobby_hall.json` | `assets/exports/lobby/_hall_spawn.jpg`, `_hall_lifts.jpg`, `_hall_side.jpg`, `_hall_overview.jpg`, `build/LOBBY_PREVIEW.blend` |

- `build/` is not committed. Run the generator before any `rojo serve`/`rojo build`/`rojo sourcemap` of the Lobby project, and again after changing `tools/scene`.
- Rojo owns `Workspace.LobbyHall`: Studio edits inside it are overwritten on the next sync, so change the generator instead. Other Workspace content is kept (`$ignoreUnknownInstances`); delete the template `Baseplate` and `SpawnLocation` of a new place by hand.
- If live sync does not apply `Lighting.Technology`, set it to `Future` in Studio once; `rojo build` output already has it.
- The preview rebuilds the generated parts, lights and sign text in EEVEE with a player stand-in. It shows layout, scale and mood, not the exact Roblox render. Keep the volumetric tile size at 8 for full-resolution renders; finer settings reset the GPU driver on the development machine.
- Layout (studs): floor 128 × 106, ceiling at 28.5. Lifts at Z = 53 and X = 48 / 24 / 0 / −24 / −48 for `Lift A`–`E` (A is on the left as seen from the spawn); boarding markings at Z 34–44; exits at Z = 30. Spawn `HallSpawn` at (0, 0.1, −34) facing +Z. Briefing console at (0, −4) with the `SignalSource` radio.
- Lighting: `Future` technology, ClockTime 0, Brightness 0, Atmosphere density 0.3, Bloom and ColorCorrection. The six ceiling `SurfaceLight` panels cast shadows; lift car lights, the console light, the two screens, the requisitions room light and the blast-door beacon do not.
- Sound IDs in `AmbienceConfig` are empty by default; set them to audio the experience owner can use. Empty IDs create no sounds.
- The base camp kit from the first L-06 direction (`tools/blender/camp_kit.py`, `ENV_CAMP_*`/`PROP_CAMP_*`) is not used by the hall.

## 7. Meta systems (planned, L-07–L-11)
All persistent data and grants are server-only. Clients display data and send validated requests; they never report rewards.

| Task | System | Station in the hall | Depends on |
|---|---|---|---|
| L-07 | Player data: one DataStore profile per player (schema version, session lock, retries, autosave, save on leave and `BindToClose`) | — | — |
| L-08 | Leaderboard: per-player stats (missions, escapes); top list from an OrderedDataStore, refreshed on a bounded interval | `Leaderboard.Screen`, left wall | L-07; stats come from mission results (L-05) |
| L-09 | Evidence Archive: evidence each player has recovered, recorded by the server from mission results | `EvidenceArchive.Screen`, right wall | L-07, L-05; evidence items in the Game place |
| L-10 | Coins + upgrade shop: coins granted by the server from mission results; upgrades bought through a validated remote | `Requisitions` counter, room by the spawn | L-07, L-05; economy design (below) |
| L-11 | Starter pack (Robux): Developer Product handled in `MarketplaceService.ProcessReceipt`, granted once per receipt | `Requisitions` | L-07, L-10; published experience and product ID |

- Scope: GDD §12 excludes trading/economy from the first release. On 2026-12-08 the developer brought a lobby coin shop and a paid starter pack into scope. Player-to-player trading stays out of scope.
- Before L-10, write down and get approval for: coin sources and amounts, the upgrade list with prices, and a rule for how far upgrades may change co-op balance and horror tension. Before L-11: the starter pack contents and price.
