---
name: Godot Pixel Art
description: Build this Godot 4 taxi game in statically typed GDScript and generate PS1-style pixel art with the Pollinations MCP, then clean it, downscale it to 128x128, import it lossless and wire it into billboards and SpriteFrames. Use for any Godot work in this project, or when asked for sprites, textures or icons.
---

# Godot Pixel Art — SHIFT TAXI

Use this skill for every Godot 4 task in this project, and whenever a sprite,
texture or icon is requested. `AGENTS.md` holds the short, binding rules; this
file holds the workflow and the details.

## Tools

- **`godot` MCP** — run/stop the project, read debug output, create and edit
  scenes and nodes. Prefer it over hand-editing `.tscn` files.
- **`pollinations` MCP** — remote image generation (`generateImage`;
  `listModels` discovers the available image models).
- **Shell + file tools** — download images, run headless Godot scripts, edit
  `.gd` / `project.godot` / `.import`.

Tool names on the MCP servers can change between versions. List the server's
tools and use the ones it actually exposes; do not invent tool names. If a
required tool is missing, say so instead of pretending it ran.

## Project invariants

- Godot 4.7, GDScript only, **static typing everywhere**.
- Viewport **640x360**, window 1280x720, stretch mode `viewport`, scale mode
  `integer`.
- **Nearest** filtering: canvas default `0`; textured 3D materials
  `texture_filter = 2`; billboards `texture_filter = 0`.
- Pixel snapping on for 2D transforms and vertices.
- Character frames are **128x128**, transparent, pixel-aligned.
- Textures import **lossless** (`compress/mode=0`, `detect_3d/compress_to=0`).
- The game is 3D: sprites are billboards (`AnimatedSprite3D`) in the world and
  `Control` draw code in the HUD/GPS, never `Sprite2D` game entities.

## Workflow

### 1. Inspect

Read `project.godot`, `AGENTS.md`, the scene tree and the scene's script before
changing anything. Note the current main scene (`Scenes/main/Main.tscn`) and what
already works.

### 2. Specify the assets

Before generating, pin down for each sprite: name, size, view, and where it is
used. Defaults for this project:

| Asset | Size | Notes |
|---|---|---|
| Passenger frame | 128x128 | five frames in `Passenger.tscn`, billboard scale 2 |
| Road / pavement | 512-2048 | seamless, tiling world texture |
| Prop / icon | 32x32 or 64x64 | only if a scene needs it |

Keep one light direction (top-left) for the whole project.

### 3. Generate with Pollinations

Prompt template (one subject per image):

```
pixel art, <subject>, <view>, single sprite, centered, limited color palette,
clean 1px dark outline, flat shading, no anti-aliasing, no text,
plain solid magenta (#ff00ff) background
```

- Use a flat single-color background so it can be removed cleanly. Choose
  bright green (`#00ff00`) if the subject itself contains magenta.
- Generate 2-4 candidates and keep the best. Do not accept the first result
  blindly.
- Save the untouched generation in `res://Sprites/raw/<name>_raw.png` (keep the
  original for re-processing at another size or palette).
- If the generator returns a URL, download it with the shell. If it returns
  base64, decode it to a file. Verify the file exists and is a valid PNG before
  continuing.

### 4. Clean and downscale (mandatory)

Raw AI output is **not** pixel art. Always convert it. This project has no
Python or ImageMagick, so use the bundled Godot helper, which removes the
background colour found in the top-left corner and downsizes with
nearest-neighbour sampling:

```powershell
& "C:\Users\Erick\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tools/pixelize.gd -- res://Sprites/raw/<name>_raw.png res://Sprites/characters/<name>.png 128 128
```

- Last two arguments are the final size. Characters are 128x128; `0` as height
  keeps the aspect ratio.
- Optional 5th argument: background tolerance (default 60). Raise it (for
  example 90) if a fringe of the background colour remains; lower it if parts
  of the sprite became transparent.
- If the result is noisy or muddy, regenerate with a simpler prompt and fewer
  colors instead of patching pixels.
- The helper only removes the border-connected background. If the sprite has
  enclosed background holes, regenerate with a cleaner prompt.

Never place a raw generation directly into the game.

### 5. Verify

- Open the PNG and check: correct size, transparent background, no stray
  pixels, no leftover background fringe, clean silhouette.
- If the sprite drifted off the grid or is cropped, regenerate rather than
  rescale with a non-integer factor.

### 6. Import lossless

New PNGs default to VRAM compression when Godot detects them in 3D, which
destroys pixel art. After importing, check the `.import` file and keep:

```ini
compress/mode=0
detect_3d/compress_to=0
```

Use `mipmaps/generate=false` for billboards, `true` for tiling world textures.
Then re-import:

```powershell
& "C:\Users\Erick\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
```

### 7. Wire into scenes

- **Passenger frames**: add the texture to the `SpriteFrames` sub-resource of
  `Scenes/passenger/Passenger.tscn`; the animation advances one frame per
  second at 5 FPS. Keep every frame 128x128.
- **Billboards**: `AnimatedSprite3D` / `Sprite3D` with `billboard = 2` and
  `texture_filter = 0`; integer scale (currently 2).
- **World textures**: `StandardMaterial3D.texture_filter = 2` (nearest with
  mipmaps) and an integer `uv1_scale`.
- **HUD / GPS**: drawn with `_draw()` in 640x360 / 256x160 coordinates; keep
  positions integer and use `ThemeDB.fallback_font`.
- Prefer the `godot` MCP scene tools. If you must edit a `.tscn` by hand, keep
  `[ext_resource]` ids and `load_steps` consistent.

### 8. Run

Run the project with the `godot` MCP (`run_project`) and read the debug output
(`get_debug_output`). Fix every error and warning and run again. Do not claim
success without a clean run; if running is impossible, say so.

Common failures:

| Symptom | Cause / fix |
|---|---|
| Blurry sprites | Texture filter not nearest, or VRAM compression (`detect_3d`) |
| Sprite invisible | Wrong path, not imported, alpha fully transparent, or frame index out of range |
| Background fringe | Tolerance too low, or background not flat |
| `Invalid call` / type error | Missing static type, unknown `class_name`, wrong node class |
| Scene loads but script does not | Script not attached, or `.tscn` points to a moved file (check path case) |

## Animation

AI frames of the "same" character are rarely consistent. Prefer, in order:

1. **Animate in Godot** — bob, squash/stretch, rotation, flash on hit via
   `Tween` or `AnimationPlayer`. Most reliable.
2. **Manual frame edits** for small limb or head shifts.
3. **Image-to-image variants**, then run each through the same cleaning step
   and compare silhouettes before accepting.

Idle 2-4 frames, walk 4-6 frames, every frame on the same canvas size (128x128).

## GDScript patterns

```gdscript
# Typed node handle, no Variant
@onready var animated_sprite_3d: AnimatedSprite3D = $AnimatedSprite3D

func set_passenger() -> void:
	animated_sprite_3d.frame = randi_range(0, 4)
```

```gdscript
# Typed containers and class constants
var chunks: Dictionary[Vector2i, CityChunk] = {}

const STEP: float = 30.0
```

- `_physics_process` for movement, `_process` for visuals and timers.
- Input Map actions only when adding new controls; never add another hard-coded
  key without migrating the handler.
- Use `@onready` / `@export` / signals instead of long node paths.
- Guard optional references (`if tree_scene != null`, `if is_instance_valid(...)`).

## Completion checklist

- [ ] Project settings verified (640x360, integer, nearest, snapping)
- [ ] Every sprite cleaned, transparent, nearest-filtered, pixel-aligned
- [ ] Textures imported lossless (no VRAM compression)
- [ ] Raw generations kept in `res://Sprites/raw/`
- [ ] Frames share one canvas size (128x128)
- [ ] Scenes load and the project runs with zero errors and warnings
- [ ] Report lists files created/changed and anything not tested
