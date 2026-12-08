# UNKNOWN — Architecture and Repository Guide
Version: 1.0 | Status: Foundation baseline

## 1. Repository structure

```text
UNKNOWN/
├── docs/
│   ├── GDD.md
│   ├── TECHNICAL_DESIGN.md
│   ├── ARCHITECTURE.md
│   ├── ASSET_GUIDELINES.md
│   ├── DEVELOPMENT_TASKS.md
│   └── CLAUDE_WORKFLOW.md
├── assets/
│   ├── blender/
│   │   ├── environment/
│   │   ├── characters/
│   │   ├── monsters/
│   │   ├── props/
│   │   └── animations/
│   ├── textures/
│   ├── audio/
│   └── references/
├── src/
│   ├── ReplicatedStorage/
│   │   ├── Shared/
│   │   ├── Config/
│   │   └── Remotes/
│   ├── ServerScriptService/
│   │   ├── Bootstrap.server.lua
│   │   ├── Services/
│   │   └── AI/
│   ├── ServerStorage/
│   │   └── Assets/
│   ├── StarterPlayer/
│   │   └── StarterPlayerScripts/
│   │       ├── Bootstrap.client.lua
│   │       ├── Controllers/
│   │       └── Components/
│   ├── StarterGui/
│   └── Workspace/
│       └── Map/
├── tests/
│   ├── unit/
│   └── integration/
├── .github/
│   └── workflows/
├── default.project.json
├── rokit.toml
├── stylua.toml
├── selene.toml
├── .gitignore
└── README.md
```

## 2. Module boundaries
- Shared: types, immutable constants, safe utility functions.
- Config: tunable values and feature configuration.
- Remotes: remote definitions/registry; server still validates every request.
- Services: server-owned gameplay domains.
- AI: perception, state machine, navigation, combat behavior.
- Controllers: client-side input and presentation controllers.
- Components: reusable client presentation components.
- ServerStorage: server-only models and assets where appropriate.
- Workspace: world instances and map integration.

## 3. Suggested server services
- NetworkService: remote creation, request validation, rate limiting (implemented M1).
- PlayerService: player lifecycle and state.
- MatchService: session state and transitions.
- InventoryService: authoritative item ownership.
- InteractionService: interaction registration and validation.
- ObjectiveService: objective graph and completion.
- MonsterService: monster lifecycle and AI orchestration.
- DamageService: damage and downed/death rules.
- AudioService: server-triggered gameplay audio events where needed.
- DataService: persistence and progression.

## 4. Suggested client controllers
- InputController.
- CameraController.
- InteractionController.
- InventoryController.
- FlashlightController.
- HUDController.
- AudioController.
- EffectsController.

## 5. Rojo workflow
- Keep source-controlled Luau and configuration in the filesystem.
- Map source folders to Roblox services using the Rojo project file.
- Use Studio for map editing and asset integration.
- Treat imported meshes, MeshPart properties, and complex scene content as Studio-managed assets unless a tested pipeline explicitly supports them.
- Do not assume Rojo sync supports every Roblox Instance property or binary asset workflow.
- Use a dedicated integration test place or branch before syncing risky changes.

### Rojo mapping (M0)
`default.project.json` maps code folders only:

| Filesystem | Roblox |
|---|---|
| `src/ReplicatedStorage/{Shared,Config,Remotes}` | `ReplicatedStorage.{Shared,Config,Remotes}` |
| `src/ServerScriptService/Bootstrap.server.lua` | `ServerScriptService.Bootstrap` (Script) |
| `src/ServerScriptService/{Services,AI}` | `ServerScriptService.{Services,AI}` |
| `src/StarterPlayer/StarterPlayerScripts/Bootstrap.client.lua` | `StarterPlayer.StarterPlayerScripts.Bootstrap` (LocalScript) |
| `src/StarterPlayer/StarterPlayerScripts/{Controllers,Components}` | `StarterPlayer.StarterPlayerScripts.{Controllers,Components}` |
| `src/StarterGui` | `StarterGui` (`$ignoreUnknownInstances: true`) |

- Services themselves have no `$path`, so Rojo leaves any Studio-created instance in them untouched. Rojo fully owns the mapped folders: anything inside them that is not on disk is removed on sync.
- `Workspace` (map) and `ServerStorage/Assets` (imported models) are **Studio-managed and not mapped**. Giving them a `$path` would make Rojo delete Studio-built content. `src/Workspace/` and `src/ServerStorage/Assets/` from §1 are therefore not created.
- The bootstrap scripts are explicit entries in the project file because their parent services are not `$path`-mapped.
- `.gitkeep` files are excluded with `globIgnorePaths`.
- `src/ReplicatedStorage/Shared/RojoSyncCheck.lua` exists only to verify sync (M0-07). Remove it in M1.

## 6. Source of truth
- Code and text configuration: Git repository.
- Blender originals: `assets/blender/`.
- Texture originals: `assets/textures/`.
- Imported Roblox assets: documented asset IDs and/or versioned model files where practical.
- Map assembly: Roblox Studio, with documented naming and ownership.
- Game design decisions: `docs/`.

## 7. Naming
Scripts/modules: PascalCase.
Local variables/functions: idiomatic Luau camelCase.
Constants: UPPER_SNAKE_CASE where appropriate.
Instances: descriptive PascalCase or category-prefixed asset names.
Remote names: verb + noun, e.g. `RequestItemPickup`.

## 8. Dependency rules
- Client controllers must not require server-only modules.
- Shared modules must not contain secrets or authoritative player data.
- Services should communicate through explicit interfaces/events rather than hidden cross-module state.
- Avoid circular requires.
- Bootstrap should initialize dependencies in a documented order.

## 9. Bootstrap and module lifecycle (M1-01/M1-02)
- `Bootstrap.server.lua` loads `ServerScriptService.Services` in `SERVICE_ORDER`; `Bootstrap.client.lua` loads `PlayerScripts.Controllers` in `CONTROLLER_ORDER`. Both use `Shared/Lifecycle`.
- The order list is the documented initialization order. A new service/controller is not started until it is added to the list; unlisted ModuleScripts produce a warning.
- Module contract: a ModuleScript returns a table with optional `init()` and `start()`.
  - `init` runs for every module in order before any `start`. Set up own state; do not use other modules' runtime state.
  - `start` runs for every module in order after all `init`. Connect events and spawn loops here.
  - Neither may yield. Long-running work goes in `task.spawn`/`task.delay` inside `start`. Exception: client controllers may `WaitForChild` remotes the server created before `Ready` (the client bootstrap already waits for `PlayerGui` and `Remotes`).
  - Modules may `require` siblings directly; avoid circular requires.
  - Private helpers of a service live as children of it (`Services/MatchService/init.lua` + `MatchRules.lua`), not as siblings, so the loader does not treat them as services.
- Order lists live in `LoadOrder` ModuleScripts beside each bootstrap (one per place, see §10).
- Game server: `NetworkService` → `PlayerService` → `MatchService`. Lobby server: `NetworkService` → `PartyService`. Lobby client: `LiftDisplayController` → `PartyController` → `BriefingController`.

## 10. Places (L-01)
The experience has two places, each with its own Rojo project:

| Project | Place | Serve |
|---|---|---|
| `default.project.json` | Game (facility) | `rojo serve` (port 34872) |
| `lobby.project.json` | Lobby (start place) | `rojo serve lobby.project.json --port 34873` |

- Shared by both: `src/ReplicatedStorage/Shared`, `src/ReplicatedStorage/Config`, `Bootstrap.server.lua`, `Bootstrap.client.lua`, `NetworkService`, `StarterPlayerScripts/Components`.
- Per place: `Remotes/RemoteDefinitions`, `ServerScriptService/LoadOrder`, `StarterPlayerScripts/LoadOrder`, Services, Controllers.
- Lobby-only code lives under `src/Lobby/` mirroring Roblox services. `NetworkService` is mapped into the lobby's `Services` folder as an explicit child.
- Each place is its own Studio file; open both and connect each to its Rojo port.
- VS Code's Luau LSP uses the Game sourcemap; lobby code is type-checked with a separate sourcemap (see TECHNICAL_DESIGN §10).

## 11. Shared modules (M1)
| Module | Purpose |
|---|---|
| `Shared/Attributes` | Attribute name constants (`BootstrapState`, `MatchState`, `MatchPhaseEndsAt`, `PlayerState`, `IsReady`) |
| `Shared/GameState` | `MatchState` / `PlayerState` types and transition tables |
| `Shared/StateMachine` | Generic validated FSM over a transition table |
| `Shared/Signal` | Synchronous event with per-handler error isolation |
| `Shared/RateLimiter` | Token bucket per key (injectable clock) |
| `Shared/Validate` | Remote argument validators |
| `Shared/Logger` | `[UNKNOWN][System]` logging; `debug` only in Studio |
| `Shared/Lifecycle` | Ordered `init`/`start` loader used by both bootstraps |
| `Config/MatchConfig` | Match tuning values |
| `Remotes/RemoteDefinitions` | Remote registry: argument schema + rate limit per request |

Pure modules (`StateMachine`, `Signal`, `RateLimiter`, `Validate`, `GameState`, `MatchRules`) must not use Roblox APIs so they stay unit-testable in Lune.
- Any load, duplicate-name, `Init` or `Start` failure stops startup and logs the module name with a traceback.
- Server state is published as the `BootstrapState` attribute on `ReplicatedStorage`: `Starting` → `Ready` | `Failed`. The client starts controllers only on `Ready`, warns after 10 s of waiting, and does not start controllers on `Failed`. This attribute is a startup signal, not a security boundary.
