# UNKNOWN — Lobby Design
Version: 1.1 | Status: Approved by developer 2026-12-08; revised the same day (indoor hall, five lifts, meta systems) | Milestone: L (prioritised before M2)

## 1. Decisions
| Topic | Decision |
|---|---|
| Architecture | Separate **Lobby place** (start place) and **Game place** in one experience. Parties teleport to a reserved Game server. |
| Grouping | Physical **party lifts**, **five**, `Lift A`–`Lift E`. The first player into an empty lift **creates a room** (team size 1–4, public or friends only); others then walk in to join, a countdown runs and the lift descends. Room creation chosen by the developer on 2026-12-09. |
| Private play | The creator picks **friends only** when creating the room; the leader can switch it later (friends of the leader may join). |
| Briefing | Mission briefing panel shown to party members while the lift fills. |
| Setting | **Intake hall inside the facility** (sector B1): sealed surface blast door behind the spawn, five caged descent lifts along the far wall, holographic briefing console in the centre. The layout pattern comes from a reference lobby the developer supplied; no art, icons or text are taken from it. |
| Meta | Leaderboard of player stats, Evidence Archive, coins + upgrade shop, Robux starter pack (§7). Built after the hall, one system at a time. |
| Camera | Third person in the lobby; first person in the Game place. |

## 2. Flow
1. Player joins the Lobby place and spawns in the intake hall, facing the lifts.
2. Walking into an empty lift's `Zone` (server-detected) makes the player its creator and leader; the lift is `Creating` and nobody else can join. The creator gets the **Create Room** card: team size (1 to the lift's `Capacity`) and Public / Friends. **Create Room** opens the room (`Filling`); **Cancel**, walking out, or 20 s without creating frees the lift (`SetupTimeout` notice).
3. Others walk in to join (server-detected). The room starts a 20 s countdown when created; a full room shortens it to 5 s; the leader can press **Start now**.
4. Walking out, pressing **Leave**, dying or disconnecting removes the player; the next member becomes leader. An empty lift returns to `Idle`.
5. At zero (or on **Start now**) the lift locks (`Launching`); joins/leaves are refused.
6. L-04: the server reserves a Game server, stores the party manifest in MemoryStore keyed by the reserved server's `PrivateServerId`, and teleports the party. Until then the launch is **simulated** (Studio, or `PlaceConfig.GAME_PLACE_ID == 0`): members are moved to the lift exit and notified.
7. L-05: the Game server reads the manifest, admits only listed players, starts when all arrive (or after a timeout), and teleports everyone back to the Lobby after results.

### 2.1 Room UI
Minimal dark UI that matches the hall: near-black cards with a thin amber edge, light text, amber primary buttons and selections, amber accent bar (`LobbyComponents/LobbyTheme`). `PartyController` reads the lift attributes and drives `LobbyComponents/RoomPanel`, a card at the bottom centre that slides in:
- **Create Room** (creator, lift `Creating`): Players 1–4 (sizes above the lift's `Capacity` hidden), Access Public / Friends, `Closes in Ns`, Cancel, Create Room.
- **Room** (members, `Filling`/`Launching`): lift name, `n / size`, public or friends-only, one slot per seat (leader marked), `DESCENT IN Ns` with a draining amber bar, Leave; the leader also gets Friends only and Start now; others see `Waiting for the leader`.
- Notices are a small dark toast at the top; the mission briefing card sits top right. Panels shrink on short screens (`UIScale`, down to 0.7).

## 3. Lift state
`Idle → Creating → Filling → Launching → Idle`, `Creating → Idle` (cancelled, creator left or setup timed out), `Filling → Idle` (everyone left). Table in `PartyService/PartyRules.LIFT_TRANSITIONS`.

## 4. Lift model contract (Workspace)
- A `Model` tagged `PartyLift`, unique `Name` (shown to players).
- Child `BasePart` **`Zone`**: boarding volume (invisible, `CanCollide`/`CanQuery`/`CanTouch` off).
- Child `BasePart` **`Exit`**: where removed/rejected players are placed.
- Optional attribute `Capacity` (1–4, default 4).
- Optional child `BasePart` **`Counter`**: where the client draws the member counter (`0/4` and status, a BillboardGui 6 × 1.8 studs). Without it the counter floats above the `Zone`.
- Server-written attributes (read-only for clients): `LiftState`, `LiftMembers` (comma-separated UserIds, leader first), `LiftCapacity`, `LiftLaunchAt` (server time), `LiftFriendsOnly`, `LiftLeader`, `LiftSetupEndsAt` (server time the room setup expires, while `Creating`). `LiftCapacity` is the room size chosen at creation, and the lift's `Capacity` while `Idle`/`Creating`.
- Player attribute `PartyLift` = lift name while in a party.
- `tools/scene/LobbyHall.luau` builds the five hall lifts to this contract. `tests/unit/LobbyHall.spec.luau` checks it: tag, unique names, `Zone`/`Exit`/`Counter`, `Capacity`, zone collision flags, exits, counters and spawn outside every zone.

## 5. Security
- Membership is decided by the server from character positions (4 Hz zone scan); clients never claim to join.
- `RequestCreateRoom`, `RequestStartNow`, `RequestLeaveParty` and `RequestSetFriendsOnly` are validated (argument types and ranges, rate limit, membership, creator/leader-only, lift state). The room size is clamped to the lift's `Capacity` on the server.
- A lift being set up refuses other players (`Creating` notice), so nobody can join a room before its creator has chosen its size and access.
- Friends-only is checked with `Player:IsFriendsWithAsync` against the current leader at join time.
- The party manifest will never travel through client-modifiable `TeleportData` (L-04).

## 6. Scene direction (L-06)
A dark, minimal intake hall with amber neon (direction set by the developer on 2026-12-09, after a white variant; ceiling and light balance revised 2026-12-10): dark warm-grey walls, small 4 × 4 dark floor tiles, a 4 × 4 ceiling grid with rows of recessed white light panels in dark bezels, amber light pooling on the floor in front of each lift, an amber neon strip high on the side walls and the spawn wall and a thin amber line along their baseboards, amber trim around the five lift openings and lift cars that glow amber inside. Signs and screens are near-black panels with an amber border and light text. Few props: the briefing console on an amber-ringed dais, four warm floor lamps, two benches, two planters. No haze. A member counter (`0/4`) sits in the empty top half of each lift sign. Players spawn in front of the sealed `SURFACE ACCESS` blast door and face the lifts (+Z). Feature stations stand where players will look for them; as seen from the spawn: the Leaderboard screen on the left wall (+X), the Evidence Archive terminal on the right wall (−X) and the Requisitions desk against the right wall by the spawn. Until their systems exist, the screens show placeholder text (`ACCESS RESTRICTED`, `AWAITING DATA LINK`, `OFF DUTY`).

### 6.1 Pipeline (implemented)
| Step | Tool | Output |
|---|---|---|
| Generate | `lune run tools/scene/build` (layout in `tools/scene/LobbyHall.luau`, primitives in `tools/scene/Kit.luau`) | `build/LobbyHall.rbxm`, `build/lobby_hall.json` |
| Sync | `lobby.project.json`: `Workspace.LobbyHall` ← `build/LobbyHall.rbxm`; `Lighting` properties, `Atmosphere`, `ColorCorrection`, `Bloom` | Lobby place via `rojo serve lobby.project.json --port 34873`, or `rojo build lobby.project.json -o build/Lobby.rbxl` |
| Ambience | `AmbienceController` (client) + `Config/AmbienceConfig` | Optional ambient loop; positional signal loop on the `SignalSource`-tagged radio |
| Concept preview | `tools/blender/lobby_preview.py` (headless Blender, `-- . [--quick] [--shot=N]`), reads `build/lobby_hall.json` | `assets/exports/lobby/_hall_spawn.jpg`, `_hall_lifts.jpg`, `_hall_leaderboard.jpg`, `_hall_archive.jpg`, `_hall_overview.jpg`, `build/LOBBY_PREVIEW.blend` |

- `build/` is not committed. Run the generator before any `rojo serve`/`rojo build`/`rojo sourcemap` of the Lobby project, and again after changing `tools/scene`.
- Rojo owns `Workspace.LobbyHall`: Studio edits inside it are overwritten on the next sync, so change the generator instead. Other Workspace content is kept (`$ignoreUnknownInstances`); delete the template `Baseplate` and `SpawnLocation` of a new place by hand.
- If live sync does not apply `Lighting.Technology`, set it to `Future` in Studio once; `rojo build` output already has it.
- The preview rebuilds the generated parts, lights, SurfaceGui panels and text, and a stand-in for each lift counter, in EEVEE with a player figure and a compositor bloom; the world colour is `Lighting.Ambient` and the bloom follows `Lighting.Bloom` from `lobby.project.json`. It shows layout, scale and mood, not the exact Roblox render (no rounded corners, Blender's font, different light falloff; Roblox draws the accent Neon more yellow than Blender). Do not add volumetrics with a tile size below 8 at full resolution; that reset the GPU driver on the development machine.
- Layout (studs, constants at the top of `LobbyHall.luau`): floor 128 × 84 (Z −22 to 62) in 4 × 4 tiles (`TILE`), ceiling at 28 with 4 × 4 panels over the open hall and 20 recessed 8 × 1.6 light panels (rows at Z −12 / 0 / 12 / 24 / 36, columns at X ±12 / ±36). Components are sized to a 5.3-stud character; the room keeps its height. Lift openings 12 wide × 11 high; cars 10 × 10 × 10 at Z = 50 and X = 48 / 24 / 0 / −24 / −48 for `Lift A`–`E` (A is on the left as seen from the spawn); zones 8 × 8; exits at Z = 30; 9 × 3.6 signs just above the openings with the counters at Y 14.9 in their top half; the `DESCENT LIFTS` header above the signs and an amber strip along the lift wall at Y 21. Intake doors 20 × 13. Spawn `HallSpawn` at (0, 0.1, −13) facing +Z. Briefing console at (0, 10): a 9-stud table with its top at 3 (waist height), the `SignalSource` radio, two benches and four lamps. Leaderboard: 15 × 8.5 standing screen at (59.5, 8, 16) turned 70° toward the spawn. Evidence Archive: 14 × 8 standing screen at (−59.5, 8, 24) turned −70°. Requisitions: desk 3 high at (−59, −12) with a wall screen above it.
- Lighting: `Future` technology, ClockTime 0, Brightness 0, Ambient 0.4 warm grey (below about 0.3 the ceiling and walls render pitch black in Studio), ExposureCompensation 0.2, Atmosphere density 0, Bloom (0.9, size 28, threshold 1, so the neon glows) and ColorCorrection (contrast and saturation 0.1, warm tint). 40 lights: 20 recessed ceiling panels (the 4 central ones cast shadows), 6 amber side-wall strip segments, 5 amber lift-car glows, 5 amber glows in front of the lift openings and 4 lamps. The Blender preview reads Ambient and Bloom from `lobby.project.json`.
- Sound IDs in `AmbienceConfig` are empty by default; set them to audio the experience owner can use. Empty IDs create no sounds.
- The base camp kit from the first L-06 direction (`tools/blender/camp_kit.py`, `ENV_CAMP_*`/`PROP_CAMP_*`) is not used by the hall.

## 7. Meta systems (planned, L-07–L-11)
All persistent data and grants are server-only. Clients display data and send validated requests; they never report rewards.

| Task | System | Station in the hall | Depends on |
|---|---|---|---|
| L-07 | Player data: one DataStore profile per player (schema version, session lock, retries, autosave, save on leave and `BindToClose`) | — | — |
| L-08 | Leaderboard: per-player stats (missions, escapes); top list from an OrderedDataStore, refreshed on a bounded interval | `Leaderboard.Screen`, left wall | L-07; stats come from mission results (L-05) |
| L-09 | Evidence Archive: evidence each player has recovered, recorded by the server from mission results | `EvidenceArchive.Screen`, right wall | L-07, L-05; evidence items in the Game place |
| L-10 | Coins + upgrade shop: coins granted by the server from mission results; upgrades bought through a validated remote | `Requisitions` desk, right wall by the spawn | L-07, L-05; economy design (below) |
| L-11 | Starter pack (Robux): Developer Product handled in `MarketplaceService.ProcessReceipt`, granted once per receipt | `Requisitions` | L-07, L-10; published experience and product ID |

- Scope: GDD §12 excludes trading/economy from the first release. On 2026-12-08 the developer brought a lobby coin shop and a paid starter pack into scope. Player-to-player trading stays out of scope.
- Before L-10, write down and get approval for: coin sources and amounts, the upgrade list with prices, and a rule for how far upgrades may change co-op balance and horror tension. Before L-11: the starter pack contents and price.
