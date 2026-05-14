# Batchm8

A SpriteBatch sprite-sheet library for [LÖVE](https://love2d.org/).

One image → one shared `SpriteBatch` → **one GPU draw call per atlas per frame**,
regardless of how many sheets or instances use that image. Instances share quads
and templates; each one only owns a tiny timer and frame counter.

---

## Installation

Drop `batchm8.lua` anywhere in your project and require it:

```lua
local Batchm8 = require("lib.batchm8")   -- adjust path as needed
```

---

## Workflow

```
loadImage → newSheet(s) → define → newInstance → (per frame) flush → draw(s) → present
```

1. **`Batchm8.loadImage`** — load a texture and register it by name.
2. **`Batchm8.newSheet`** — slice a grid region of that texture into frames. Multiple sheets from the same registered name share one `SpriteBatch` automatically.
3. **`sheet:define`** — declare named animation templates (blueprints).
4. **`sheet:newInstance`** — spawn one independent playback instance per character.
5. **Each frame**: `Batchm8.flush(name)` → all `inst:draw()` calls (any sheet, same atlas) → `Batchm8.present(name)`.

---

## Quick start

```lua
local Batchm8 = require("lib.batchm8")

local heroSheet, playerSheet
local heroes = {}
local player  = {}

function love.load()
    -- 1. Load texture into the registry
    Batchm8.loadImage("assets/atlas.png", "atlas")

    -- 2a. Slice the hero region (first sheet sets the shared batchSize)
    heroSheet = Batchm8.newSheet("atlas", {
        frameWidth  = 16,
        frameHeight = 16,
        offsetY     = 64,
        frameCount  = 8,
        batchSize   = 600,   -- size for ALL sprites on this atlas combined
    })
    heroSheet:define("idle", { frames = {1,2,3,4}, frameRate = 10 })
    heroSheet:define("run",  { frames = {5,6,7,8}, frameRate = 10 })

    -- 2b. Slice the player region (reuses the shared batch — no batchSize needed)
    playerSheet = Batchm8.newSheet("atlas", {
        frameWidth  = 16,
        frameHeight = 16,
        offsetY     = 0,
        frameCount  = 8,
    })
    playerSheet:define("idle", { frames = {1,2,3,4}, frameRate = 10 })
    playerSheet:define("run",  { frames = {5,6,7,8}, frameRate = 10 })

    -- 3. Spawn instances
    player.inst = playerSheet:newInstance("idle")

    local W, H = love.graphics.getDimensions()
    for i = 1, 50 do
        heroes[i] = {
            inst  = heroSheet:newInstance(i % 3 == 0 and "idle" or "run"),
            x     = math.random(0, W),
            y     = math.random(0, H),
        }
    end
end

function love.update(dt)
    player.inst:update(dt)
    for _, h in ipairs(heroes) do h.inst:update(dt) end
end

function love.draw()
    -- One flush → all draws from any sheet on "atlas" → one GPU call
    Batchm8.flush("atlas")
    for _, h in ipairs(heroes) do
        h.inst:draw(h.x, h.y)
    end
    player.inst:draw(player.x, player.y)
    Batchm8.present("atlas")
end
```

---

## API

### Module

#### `Batchm8.loadImage(path, name, filter)` → Image

Load an image and register it in the internal registry. The shared `SpriteBatch`
for this image is created lazily on the first `newSheet` call.

```lua
Batchm8.loadImage("assets/atlas.png", "atlas")            -- nearest filter (default)
Batchm8.loadImage("assets/tiles.png", "tiles", "linear")  -- linear filter
local img = Batchm8.loadImage("assets/ui.png")            -- load without registering
```

| param | type | default | description |
|---|---|---|---|
| `path` | string | required | File path |
| `name` | string | nil | Registry key for later lookup |
| `filter` | `"nearest"` / `"linear"` | `"nearest"` | Texture filter |

#### `Batchm8.getImage(name)` → Image

Retrieve a previously registered image by name. Errors if not found.

#### `Batchm8.flush(name)`

Clear the shared `SpriteBatch` for a registered image. Call **once per frame**,
before any `inst:draw()` calls that use this atlas.

```lua
Batchm8.flush("atlas")
```

#### `Batchm8.present(name, x, y)`

Submit the shared `SpriteBatch` to the GPU. Call **once per frame**, after all
`inst:draw()` calls that use this atlas. Optional `x`/`y` offset the entire batch.

```lua
Batchm8.present("atlas")
```

> **One flush / one present covers every sheet created from the same registered
> image name**, regardless of how many sheets or instances are involved.

---

### Sheet

#### `Batchm8.newSheet(source, opts)` → Sheet

Slice a grid of frames from a texture.

`source` can be a registered name, a file-path string, or a Love2D Image object.
When `source` is a registered name, all sheets from that name share one
`SpriteBatch` automatically.

| option | type | default | description |
|---|---|---|---|
| `frameWidth` | number | required | Width of one frame in pixels |
| `frameHeight` | number | required | Height of one frame in pixels |
| `offsetX` | number | `0` | Pixels before the first column |
| `offsetY` | number | `0` | Pixels above the first row |
| `gapX` | number | `0` | Horizontal gap between columns |
| `gapY` | number | `0` | Vertical gap between rows |
| `frameCount` | number | unlimited | Hard cap on frames parsed |
| `batchSize` | number | `2000` | Shared batch capacity — set this on the **first** sheet for a given name, sized for the total sprites across all sheets on that atlas. Ignored on subsequent sheets. |
| `filter` | string | `"nearest"` | Filter when source is a file path |

#### `sheet:define(name, opts)`

Register a named animation template. Templates are immutable blueprints — all
instances share the same data.

```lua
sheet:define("run",    { frames = {1,2,3,4}, frameRate = 12 })
sheet:define("attack", { frames = {5,6,7},   frameRate = 18, loop = false })
sheet:define("icon",   { frames = {16} })   -- single static frame
```

| option | type | default | description |
|---|---|---|---|
| `frames` | `{number}` | required | 1-based frame indices |
| `frameRate` | number | `12` | Playback speed in fps |
| `loop` | bool | `true` | Whether to loop after the last frame |

#### `sheet:flush()` / `sheet:present(x, y)`

Convenience wrappers around `Batchm8.flush` / `Batchm8.present` for the sheet's
image. Useful when you only have one sheet per atlas. When multiple sheets share
an atlas, prefer the module-level functions to make the single-call intent clear.

#### `sheet:newInstance(name)` → Instance

Spawn an independent playback instance from a named template.

#### `sheet:newSprite(frameIndex)` → Sprite

Spawn a lightweight static handle for a single frame (no timer overhead).

#### `sheet:frameCount()` → number

Total number of frames sliced from the image.

#### `sheet:quad(index)` → Quad

Return the raw `Quad` for a 1-based frame index (mainly for debugging).

---

### Instance

Each instance owns a timer and frame position. Thousands can share one template.

#### `inst:update(dt)`

Advance the animation. Call every `love.update()`.

#### `inst:draw(x, y, hFlip, vFlip, rotation, sx, sy)`

Queue the current frame into the atlas's shared `SpriteBatch`. Must be called
between `Batchm8.flush` and `Batchm8.present`.

| param | type | default | description |
|---|---|---|---|
| `x`, `y` | number | required | Draw position |
| `hFlip` | bool | `false` | Mirror horizontally |
| `vFlip` | bool | `false` | Mirror vertically |
| `rotation` | number | `0` | Rotation in radians |
| `sx`, `sy` | number | `1` | Scale factors |

#### `inst:setAnim(name, reset)`

Switch to a different template at runtime.

```lua
inst:setAnim("run")           -- restart from frame 1 (default)
inst:setAnim("run", false)    -- continue from current index, clamped
```

#### `inst:onFinish(fn)`

Register a callback fired once when a non-looping animation reaches its last
frame. Useful for chaining animations:

```lua
inst:setAnim("attack", true)
inst:onFinish(function(i) i:setAnim("idle") end)
```

#### `inst:setFrameRate(fps)` / `inst:getFrameRate()`

Override playback speed for this instance only. Pass `nil` to revert to the
template rate.

#### Playback control

```lua
inst:play()     -- resume
inst:pause()    -- hold current frame
inst:stop()     -- pause and reset to frame 1
inst:reset()    -- go to frame 1 and resume
```

#### State queries

```lua
inst:isPlaying()       -- true if advancing
inst:isFinished()      -- true if a non-looping anim has ended
inst:getCurrentFrame() -- sheet frame index currently displayed (1-based)
inst:getCurrentIndex() -- position within the template's frames array (1-based)
inst:getCurrentAnim()  -- name of the active template
```

---

### Sprite

A static handle for a single frame. Same draw path as `Instance` but with zero
timer overhead.

#### `sprite:draw(x, y, hFlip, vFlip, rotation, sx, sy)`

Same signature as `Instance:draw`.

#### `sprite:setFrame(frameIndex)` / `sprite:getFrame()`

Change or read which frame is displayed.

---

## Notes

- **One `batchSize` covers all sheets on the same atlas.** Set it on the first
  `newSheet` call for a given name, sized for the maximum total sprites you
  expect across every sheet sharing that atlas in a single frame.
- **Draw order** within the batch matches the order of `inst:draw()` calls, so
  sort your entities before the draw loop if layering matters.
- **One atlas = one draw call.** If you have sprites on a completely separate
  image file, register it under a different name and use a second
  `flush` / `present` pair for it.
- **Flipping** is handled via negative scale with an origin offset, so the
  sprite stays anchored at `(x, y)` regardless of flip direction.
- Sheets created from an unregistered file path or a raw Image object get their
  own private `SpriteBatch` and are not affected by the shared-batch system.

# cam.lua

A single-file camera module for [LÖVE](https://love2d.org/). Tracks a target
with six interchangeable damping modes, supports deadzones and preset follow
styles, screen shake, flash and fade overlays, and world bounds clamping — all
backed by LÖVE's native `Transform`.

---

## Installation

Drop `cam.lua` anywhere in your project and require it:

```lua
local Camera = require("cam")   -- adjust path if in a sub-folder
```

`DampingMode` and `FollowMode` are written as globals so they are accessible
from any file without an extra require.

---

## Quick start

```lua
local Camera = require("cam")

local cam, player

function love.load()
    player = { x = 400, y = 300, speed = 200 }

    cam = Camera:new({ mode = DampingMode.LERP, damping = 6 })
    cam:attachTarget(player)
    cam:setFollowMode(FollowMode.PLATFORMER)
    cam:setBounds(0, 0, 2000, 1500)
end

function love.update(dt)
    -- update player ...
    cam:update(dt)
end

function love.draw()
    cam:attach()
        -- world-space drawing here
    cam:detach()

    cam:drawOverlays()   -- flash / fade / deadzone debug
    -- HUD here
end
```

---

## Draw order

```
cam:attach()
    -- world geometry, sprites, physics debug
cam:detach()

cam:drawOverlays()       -- screen-space: flash, fade, deadzone markers
-- HUD / UI (unaffected by camera transform)
```

Everything between `attach` / `detach` is in world space and moves with the
camera. Everything after `detach` is in screen space. `drawOverlays` must be
in screen space so it can cover the full viewport.

---

## API

### `Camera:new(opts)` → camera

Creates and returns a new camera instance.

| field | type | default | description |
|---|---|---|---|
| `mode` | `DampingMode` | `LERP` | Starting damping mode |
| `damping` | number | `5` | Speed factor for `LERP` and `EXP_DECAY` |
| `stiffness` | number | `10` | Spring stiffness `k` for spring modes |
| `mass` | number | `1` | Spring mass `m` for spring modes |
| `smoothTime` | number | `0.3` | Target reach time for `SMOOTH_DAMP` |
| `maxSpeed` | number | `75` | Max camera speed for `SMOOTH_DAMP` |
| `threshold` | number | `0.01` | Pixel distance at which the camera snaps to the target |

---

### `cam:attachTarget(target)`

Point the camera at any table with `.x` and `.y` fields. The camera reads them
every update, so keeping the table current (e.g. from a physics body) is all
you need:

```lua
function love.update(dt)
    player.x, player.y = body:getPosition()
    cam:update(dt)
end
```

---

### `cam:update(dt)`

Advance all camera simulation — movement, shake, flash, fade. Call once per
frame in `love.update`.

---

### `cam:attach()` / `cam:detach()`

Wrap world-space draw calls between these two. The camera transform (including
shake offset) is applied inside and popped outside.

---

### `cam:drawOverlays(debug_deadzone)`

Draw screen-space overlays. Call after `cam:detach()`, before your HUD.

| param | type | description |
|---|---|---|
| `debug_deadzone` | bool\|nil | If `true`, draws teal corner markers showing the active deadzone rectangle |

---

## Damping modes

Switch at any time with `cam:setDampingMode(mode)`. Reset `velocity_x`/`velocity_y`
to `0` after switching spring modes to avoid a jerk.

| `DampingMode` | behaviour | key parameters |
|---|---|---|
| `STICKY` | Instant lock — no smoothing | — |
| `LERP` | Linear interpolation, frame-rate independent | `damping` |
| `EXP_DECAY` | Fast start, exponential slow-down | `damping` |
| `UNDER_DAMPED` | Spring with overshoot / oscillation | `stiffness`, `damping`, `mass` |
| `CRITICAL_DAMPED` | Fastest approach with zero overshoot | `stiffness`, `mass` |
| `SMOOTH_DAMP` | Unity-style smooth damp, speed-capped | `smoothTime`, `maxSpeed` |

```lua
cam:setDampingMode(DampingMode.SMOOTH_DAMP)
cam.velocity_x, cam.velocity_y = 0, 0
```

---

## Follow modes & deadzones

A deadzone is a screen-space rectangle. The camera only moves when the target
steps *outside* it — the target can move freely inside without the view
shifting. Damping still applies once the camera starts moving.

### `cam:setFollowMode(mode)`

Switch to a preset layout. The deadzone is recalculated automatically every
update, so it survives window resizes.

| `FollowMode` | deadzone shape | good for |
|---|---|---|
| `NO_DEADZONE` | none — camera always centres on target | top-down shooters, any tight follow |
| `PLATFORMER` | wide and shallow, biased slightly above centre | side-scrolling platformers |
| `TOPDOWN` | square, ¼ of the larger screen dimension | top-down RPGs, adventure games |
| `TOPDOWN_TIGHT` | square, ⅛ of the larger screen dimension | top-down action, faster games |
| `CUSTOM` | whatever you set via `setDeadzone` | anything specific |

### `cam:setDeadzone(x, y, w, h)`

Set an exact deadzone in screen pixels from the top-left. Automatically
switches `follow_mode` to `CUSTOM`.

```lua
-- 200×80 px zone centred on screen
local W, H = love.graphics.getDimensions()
cam:setDeadzone((W - 200) / 2, (H - 80) / 2, 200, 80)
```

### `cam:clearDeadzone()`

Remove the deadzone — equivalent to `NO_DEADZONE`.

---

## Bounds

### `cam:setBounds(x, y, w, h)`

Clamp the camera so it never reveals empty space outside the world rectangle.
The target stops centring near world edges, which is standard platformer
behaviour.

```lua
cam:setBounds(0, 0, WORLD_W, WORLD_H)
```

### `cam:clearBounds()`

Remove the bounds constraint.

---

## Shake

### `cam:shake(intensity, duration, frequency, axes)`

Trigger a screen shake. Multiple shakes stack and are cleaned up automatically.

| param | type | default | description |
|---|---|---|---|
| `intensity` | number | required | Peak pixel displacement |
| `duration` | number | required | Duration in seconds |
| `frequency` | number | `60` | Sample frequency — higher = jerkier / more chaotic |
| `axes` | string | `"XY"` | `"X"`, `"Y"`, or `"XY"` |

```lua
-- hit impact: short and punchy
cam:shake(8, 0.25)

-- explosion: bigger, longer, X-only rumble
cam:shake(20, 0.6, 30, "X")

-- vertical landing thud
cam:shake(12, 0.3, 45, "Y")
```

Shake is applied as a transform offset separate from `wx`/`wy`, so it does not
interfere with bounds clamping or the damping calculation.

---

## Flash & Fade

Both draw full-screen colour rectangles in screen space via `cam:drawOverlays()`.

### `cam:flash(duration, color)`

Show a solid colour overlay that disappears after `duration` seconds. Good for
hit reactions, scene cuts, or damage indicators.

```lua
cam:flash(0.1, {1, 1, 1, 1})   -- white flash on pickup
cam:flash(0.2, {1, 0, 0, 0.6}) -- red tint on damage
```

| param | type | default | description |
|---|---|---|---|
| `duration` | number | required | Seconds the flash is visible |
| `color` | `{r,g,b,a}` | `{0,0,0,1}` | Overlay colour |

### `cam:fade(duration, to_color, action)`

Lerp the screen overlay from its current colour to `to_color` over `duration`
seconds. `action` is called once when the fade finishes — use it to chain
transitions.

```lua
-- Fade to black, load next scene, fade back in
cam:fade(0.5, {0, 0, 0, 1}, function()
    loadScene("level_2")
    cam:fade(0.5, {0, 0, 0, 0})
end)
```

| param | type | description |
|---|---|---|
| `duration` | number | Seconds for the transition |
| `to_color` | `{r,g,b,a}` | Target overlay colour |
| `action` | function\|nil | Called once when the fade completes |

---

## Coordinate conversion

### `cam:worldToCamera(x, y)` → `sx, sy`

Convert a world-space position to screen coordinates. Useful for placing UI
elements that track world objects (health bars, name tags):

```lua
local sx, sy = cam:worldToCamera(enemy.x, enemy.y)
love.graphics.print(enemy.name, sx, sy - 20)
```

### `cam:cameraToWorld(x, y)` → `wx, wy`

Convert screen coordinates to world coordinates. Useful for mouse picking:

```lua
local wx, wy = cam:cameraToWorld(love.mouse.getPosition())
```

### `cam:getMouseWorld()` → `wx, wy`

Convenience shorthand for `cam:cameraToWorld(love.mouse.getPosition())`.

---

## Notes

- The camera does **not** support rotation or zoom in this version — it is a
  pure translate camera.
- `DampingMode` and `FollowMode` are globals; access them from any file without
  an extra `require`.
- Bounds clamping means the target is no longer perfectly centred near world
  edges. This is intentional and matches standard game-camera behaviour.
- Shake offset is separate from scroll position, so bounds are always respected
  even during heavy shakes.
