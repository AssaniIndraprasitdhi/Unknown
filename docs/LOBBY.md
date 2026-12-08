# UNKNOWN — Lobby Design
Version: 1.0 | Status: Approved by developer 2026-12-08 | Milestone: L (prioritised before M2)

## 1. Decisions
| Topic | Decision |
|---|---|
| Architecture | Separate **Lobby place** (start place) and **Game place** in one experience. Parties teleport to a reserved Game server. |
| Grouping | Physical **party lifts**: walk in to join (1–4), countdown, descend. |
| Private play | Party leader can set the lift to **friends only** (friends of the leader may join). |
| Briefing | Mission briefing panel shown to party members while the lift fills. |
| Setting | **Surface base camp** above the facility at night: floodlights, tents, vehicles, radios, service-lift shafts going down. |
| Camera | Third person in the lobby; first person in the Game place. |

## 2. Flow
1. Player joins the Lobby place and spawns in the base camp.
2. Walking into a lift's `Zone` joins its party (server-detected). The first member becomes leader and starts a 20 s countdown; a full party shortens it to 5 s.
3. Walking out, pressing **Leave**, dying or disconnecting removes the player. An empty lift returns to `Idle`.
4. At zero the lift locks (`Launching`); joins/leaves are refused.
5. L-04: the server reserves a Game server, stores the party manifest in MemoryStore keyed by the reserved server's `PrivateServerId`, and teleports the party. Until then the launch is **simulated** (Studio, or `PlaceConfig.GAME_PLACE_ID == 0`): members are moved to the lift exit and notified.
6. L-05: the Game server reads the manifest, admits only listed players, starts when all arrive (or after a timeout), and teleports everyone back to the Lobby after results.

## 3. Lift state
`Idle → Filling → Launching → Idle`, `Filling → Idle` (everyone left). Table in `PartyService/PartyRules.LIFT_TRANSITIONS`.

## 4. Lift model contract (Studio-built, Workspace)
- A `Model` tagged `PartyLift`, unique `Name` (shown to players).
- Child `BasePart` **`Zone`**: boarding volume (invisible, `CanCollide`/`CanQuery`/`CanTouch` off).
- Child `BasePart` **`Exit`**: where removed/rejected players are placed.
- Optional attribute `Capacity` (1–4, default 4).
- Server-written attributes (read-only for clients): `LiftState`, `LiftMembers` (comma-separated UserIds, leader first), `LiftCapacity`, `LiftLaunchAt` (server time), `LiftFriendsOnly`, `LiftLeader`.
- Player attribute `PartyLift` = lift name while in a party.
- `tools/studio/LobbyScene.lua` builds the three base camp lifts (`Lift A/B/C`) to this contract. `tools/studio/LobbyBlockout.lua` remains as a minimal test layout; running the scene script removes it.

## 5. Security
- Membership is decided by the server from character positions (4 Hz zone scan); clients never claim to join.
- `RequestLeaveParty` and `RequestSetFriendsOnly` are validated (type, rate limit, membership, leader-only, state).
- Friends-only is checked with `Player:IsFriendsWithAsync` against the current leader at join time.
- The party manifest will never travel through client-modifiable `TeleportData` (L-04).

## 6. Scene direction (L-06)
Night, light rain, sodium floodlights with strong shadows, fog toward the tree line. Response-team tents, a briefing table under a canopy, radio equipment with a looping distorted signal, parked utility vehicles, and three caged service lifts descending into a concrete shaft. Assets follow `docs/ASSET_GUIDELINES.md` (`ENV_CAMP_*`, `PROP_CAMP_*`).

### 6.1 Pipeline (implemented)
| Step | Tool | Output |
|---|---|---|
| Asset kit | `tools/blender/camp_kit.py` (headless Blender: `blender --background --factory-startup --python tools/blender/camp_kit.py -- .`) | `assets/blender/environment/camp/ENV_CAMP_KIT.blend`, `assets/exports/camp/<ASSET>.fbx`, `assets/exports/camp/_preview.png` |
| Import (optional) | Studio 3D Importer, Scale Unit = Meter | `ServerStorage.Assets.Camp.<ASSET>` (Model named exactly as the asset) |
| Scene | `tools/studio/LobbyScene.lua` (Command Bar, Edit mode) | `Workspace.LobbyScene`, terrain mud, Lighting/Atmosphere/Sky/Clouds/post-processing |
| Ambience | `AmbienceController` (client) + `Config/AmbienceConfig` | Camera-following rain, optional rain/ambient loops, positional signal loop on `SignalSource`-tagged parts |

- The scene script uses imported meshes when `ServerStorage.Assets.Camp.<ASSET>` exists (materials applied by the `<ASSET>_<Material>` part name suffix) and Part placeholders otherwise, so the lobby is playable before import.
- Layout: lift pad at Z ≈ 46 with `Lift A/B/C` at X = −36 / 0 / 36; spawn at (0, 0, −26) facing the lifts; briefing canopy with the `SignalSource` radio, tents, floodlights, generator and truck around the pad; pine ring at radius 115–190.
- Lighting: `Future` technology, ClockTime 0.5, Atmosphere density 0.42, no sun/moon/stars, Bloom and ColorCorrection. Lights are `SpotLight`/`PointLight` instances; floodlights, the canopy light and truck headlights cast shadows, while cage and tent lights do not.
- Sound IDs in `AmbienceConfig` are empty by default; set them to audio the experience owner can use. Empty IDs create no sounds.
