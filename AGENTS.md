# AGENTS.md — SHIFT TAXI

Project rules for this Godot 4 game. Follow them in every session.
Art workflow details live in the `godot-pixel-art` skill
(`.opencode/skills/godot-pixel-art/SKILL.md`); load it before touching sprites.

## Environment

- Godot 4.7.2: `C:\Users\Erick\Desktop\Tools\Godot_v4.7.2-stable_win64.exe`
- MCP servers: `godot` (run/debug/edit the project) and `pollinations` (art generation).
- Project root: `C:\Users\Erick\Desktop\Documentos\Godot\Gear-Shift`
- Main scene: `res://Scenes/main/Main.tscn` → `Scripts/game.gd` (`ShiftTaxiGame`).

## The game

Arcade 3D taxi: the car drives itself and the player wins gear-change
minigames (`TIMING`, `SEQUENCE`, `CHARGE`, `DOUBLE`). The city is infinite:
3x3 active chunks of 4x4 blocks, 30 m per cell, 120 m per chunk, rebuilt
deterministically from a world seed. Look: low-poly PS1, 640x360.

Every leg of the route also contains one **urban scenario** (`RoadScenario`)
that forces a downshift to 1st gear: a red light, a stop sign or a pedestrian
crossing. They are built in code (no external art) and appear in the order
`scenario_cycle`: red light → stop sign → pedestrian, repeating.

Scenario flow, all in `ShiftTaxiGame`:

1. `_set_route()` calls `_plan_scenarios()`: picks a cell at
   `rng.randi_range(3, path.size() - 3)`, stores `scenario_path_index`,
   `scenario_cell`, `scenario_stop` (cell – forward × `TaxiCar.STOP_GAP`) and
   spawns a `RoadScenario` rotated to face the taxi.
2. When the taxi gets within `SCENARIO_TRIGGER_DISTANCE` of `scenario_stop`,
   `_drive()` calls `_start_scenario()`, which sets `ScenarioState.APPROACH`
   and prompts `PULSA Q` (if a downshift minigame is already active it is
   reuses it as forced with target gear 1, and resolves at once if already in
   gear 1). Pressing Q starts `_begin_minigame(true, -1, 1)` — a **forced**
   minigame (`shift_forced`).
   If the taxi reaches `SCENARIO_SAFE_DISTANCE` from the stop still in
   `gear > 1`, `_check_scenario_distance()` fails the scenario immediately
   (`FAIL_SCENARIO`): the downshift must be done before that safe line, never
   waited for while stopped.
3. `_update_scenario()` drives through the remaining waypoints with
   `TaxiCar.drive_to()`, stops exactly on `scenario_stop`, then enters
   `ScenarioState.WAITING`: the pedestrian starts crossing and `scenario_timer`
   counts `SCENARIO_WAITS[kind]` seconds down.
4. Winning the forced minigame calls `_shift_success()` → `_resolve_scenario()`
   (gear 1, approach/stop/wait starts). Failing, timing out or reaching the
   safe distance without gear 1 calls `_fail()`/`_scenario_fail()` →
   `phase = "FAIL_SCENARIO"` and game over.
5. `_clear_scenario()` restores free driving, turns the light green and retires
   the plan (`scenario_path_index = -1`), otherwise `_scenario_due()` would
   re-trigger the same scenario forever. `_on_route_end()` / `_restart()` free
   the prop (`_plan_scenarios()` also frees the previous one).

While `scenario_state != ScenarioState.NONE`, the over-rev damage check is
skipped so emergency braking cannot destroy the engine.

## Scene / script map

| Scene | Script | `class_name` |
|---|---|---|
| `Scenes/main/Main.tscn` | `Scripts/game.gd` | `ShiftTaxiGame` |
| `Scenes/taxi/Taxi.tscn` | `Scripts/taxi/taxi.gd` | `TaxiCar` |
| `Scenes/taxi/CharacterModel.tscn` | `Scripts/taxi/character_model.gd` | `TaxiBody` |
| `Scenes/passenger/Passenger.tscn` | `Scripts/passenger/passenger.gd` | `PassengerModel` |
| `Scenes/city/City.tscn` | `Scripts/city/city.gd` | `CityMap` |
| `Scenes/city/Chunk.tscn` | `Scripts/city/chunk.gd` | `CityChunk` |
| `Scenes/city/Block.tscn` | `Scripts/city/block.gd` | `CityBlock` |
| `Scenes/ui/HUD.tscn` | `Scripts/ui/hud.gd` | `ShiftHUD` |
| `Scenes/ui/GPS.tscn` | `Scripts/ui/gps.gd` | `TaxiGPS` |

`Scripts/city/scenario.gd` (`RoadScenario`) has no scene on disk: `game.gd`
instantiates it in code and calls `setup(RoadScenario.Kind.RED_LIGHT |
STOP_SIGN | PEDESTRIAN)`. The enum is an `enum`, so always compare against
`RoadScenario.Kind.*` constants (`RoadScenario.Kind(x)` is not callable).

`Scenes/city/Road.tscn` and `Scenes/city/buildings/Building{1,2,3}.tscn` are plain
scenes (no script). Paths are **case-sensitive**: always write `Scenes/`,
`Scripts/`, `Sprites/`.

## GDScript rules (non-negotiable)

- Godot 4 syntax only. No Godot 3 APIs (`yield`, `KinematicBody2D`,
  `rect_position`, ...).
- Static typing everywhere: functions, variables, exports, containers.
  - `func _ready() -> void:`, `var speed: float = 0.0`
  - `var chunks: Dictionary[Vector2i, CityChunk] = {}`
  - `var passenger: PassengerModel = null`
  - `const STEP: float = 30.0`, `@export var tree_scene: PackedScene`
  - No bare `var x`. `var x := ...` only when the inferred type is obvious and
    correct.
- Every script declares a `class_name`. Cross-script variables are typed with
  that name; never leave a node handle as `Variant` and never dispatch with
  `call("method")` when the class is known.
- Shared values are defined once, as class constants, and referenced across
  scripts (`CityMap.STEP`, `TaxiCar.ARRIVAL_RADIUS`,
  `ShiftTaxiGame.DOUBLE_TARGETS`). Do not copy magic numbers into scenes,
  scripts or the HUD.
- Tabs for indentation. Files and variables `snake_case`, classes and nodes
  `PascalCase`. One script per scene, named after it (`game.gd` drives `Main`).
- `@onready`, `@export`, signals and `%UniqueName` instead of deep `get_node()`
  paths or hard-coded node strings where a unique name exists.
- Movement and physics in `_physics_process`; UI, timers and animation in
  `_process`. Tween property paths (`"rotation:y"`) must match real properties.
- Input through the Input Map. `ShiftTaxiGame._input` still compares
  `InputEventKey.keycode`; when you add or change a control, define the action
  and migrate the handler instead of adding another keycode.
- No `print()` spam in shipped code; keep meaningful `push_error()` or
  `push_warning()` only. Guard optional exported references before use.

## Rendering rules (non-negotiable)

- Viewport **640x360**, window **1280x720**, `viewport` stretch, **integer**
  scaling. The HUD is drawn in 640x360 coordinates.
- Nearest filtering: canvas default `0`, textured 3D materials
  `texture_filter = 2` (nearest + mipmaps), `AnimatedSprite3D` / billboards
  `texture_filter = 0`.
- Pixel snapping on for 2D transforms and vertices.
- Sprites sit on whole-pixel coordinates; never scale sprites by a fractional
  factor (`Passenger` billboard uses scale 2).
- Pixel-art textures import **lossless** (`compress/mode=0`) with
  `detect_3d/compress_to=0`: Godot must never VRAM-compress the art. Mipmaps
  only where a world texture needs them (roads, pavements).

Required `project.godot` values:

```ini
[display]

window/size/viewport_width=640
window/size/viewport_height=360
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="viewport"
window/stretch/scale_mode="integer"

[rendering]

2d/snap/snap_2d_transforms_to_pixel=true
2d/snap/snap_2d_vertices_to_pixel=true
textures/canvas_textures/default_texture_filter=0
textures/default_filters/use_nearest_mipmap_filter=true
```

## Asset layout

```
res://
  Scenes/            # scene tree
  Scripts/           # GDScript, grouped by system
  Sprites/
    characters/      # 128x128 passenger frames, transparent PNG
    textures/        # road / pavement world textures
    objects/         # low-poly .obj + .mtl buildings and props
  audio/             # .wav effects
  tools/             # project tooling (pixelize.gd, ...)
```

- New character frames go to `res://Sprites/characters/` at **128x128**,
  transparent background, whole-pixel content.
- New raw generations go to `res://Sprites/raw/` (never used by scenes).
- Never overwrite or delete an existing asset without saying so first; save a
  new version under a new name.
- `Sprites/Taxi-Nyc.png`, `Scenes/map.{gd,tscn}`, `Scenes/node_3d.tscn` and
  `Scripts/{car,character_body_3d}.gd` are legacy leftovers: do not extend them.

## Sprite workflow (summary)

1. Generate with the `pollinations` MCP using the prompt template in the skill.
2. Save the raw output to `res://Sprites/raw/`.
3. Convert with `tools/pixelize.gd`: remove the flat background, downscale with
   nearest-neighbour to the target size (128x128 for characters).
4. Save the clean, transparent PNG in `res://Sprites/characters/`.
5. Import lossless, no VRAM compression (`compress/mode=0`,
   `detect_3d/compress_to=0`).
6. Wire it into `Passenger.tscn` (`SpriteFrames`) on whole-pixel coordinates.
7. Re-import (`--headless --path . --import`) and run the project; fix every
   error and warning until the debug output is clean.

## Definition of done

- [ ] Project settings match the rendering block above.
- [ ] Every new sprite is transparent, nearest-filtered and pixel-aligned.
- [ ] GDScript is statically typed and has no parser/type errors.
- [ ] The project runs with zero errors and zero warnings.
- [ ] Report lists files changed and anything not tested.
