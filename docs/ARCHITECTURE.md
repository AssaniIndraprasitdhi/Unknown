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
| `src/ServerScriptService/{Services,AI}` | `ServerScriptService.{Services,AI}` |
| `src/StarterPlayer/StarterPlayerScripts/{Controllers,Components}` | `StarterPlayer.StarterPlayerScripts.{Controllers,Components}` |
| `src/StarterGui` | `StarterGui` (`$ignoreUnknownInstances: true`) |

- Services themselves have no `$path`, so Rojo leaves any Studio-created instance in them untouched. Rojo fully owns the mapped folders: anything inside them that is not on disk is removed on sync.
- `Workspace` (map) and `ServerStorage/Assets` (imported models) are **Studio-managed and not mapped**. Giving them a `$path` would make Rojo delete Studio-built content. `src/Workspace/` and `src/ServerStorage/Assets/` from §1 are therefore not created.
- The bootstrap scripts (M1-01/M1-02) are added to the project file as explicit entries when they are created.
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
