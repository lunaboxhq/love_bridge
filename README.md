# love_bridge

[LÖVE](https://love2d.org) for luna: a **bridge package** for `luna bridge`. The
LÖVE game keeps its own Lua (LuaJIT) and reaches luna's `@std` (JSON, SQLite, HTTP…) through luna's SDK. This
package adds the other direction: luna-side code calls LÖVE's API (`love.window`, `love.filesystem`, `love.timer`…)
with annotations, so the editor completes it.

Tested against **LÖVE 11.5** (the official Linux x86_64 AppImage, macOS and Windows builds), headless and, on Linux, under a virtual screen (xvfb). CI runs it on all three systems with luna 0.2.0.

## Install

In the game's directory (a luna bridge project: `luna bridge init` once):

```sh
luna bridge init
luna bridge add github.com/lunaboxhq/love_bridge
```

## Use

In the game, once, in `love.load`; `luna.update()` belongs in `love.update`:

```lua
-- main.lua
local luna = require("luna")

function love.load()
  luna.use("github.com/lunaboxhq/love_bridge/love_bridge").install(love)
end

function love.update(dt)
  luna.update()
end

function love.quit() luna.close() end
```

On the luna side (a file of `bridge/`), `require("love_bridge")` is LÖVE's API:

```lua
-- bridge/scores.lua
local love = require("love_bridge")
local M = {}

function M.save(name, points)
  return love.filesystem.write(name .. ".txt", tostring(points))
end

function M.title() return love.window.getTitle() end

return M
```

```lua
-- in the game
luna.call("scores.save", "ana", 120)
```

What is offered: `graphics`, `window`, `timer`, `keyboard`, `mouse`, `filesystem`, `system`, `audio` and
`event.quit`, each with its commonly used functions: the full list with signatures is in
[docs/API.md](docs/API.md). A function whose LÖVE module is off is not offered. Any other function is
`love.call("graphics.newFont", ...)`. `install` returns the names it offered. It also gives luna's SDK LÖVE's own sleep (`luna.config{ sleep = love.timer.sleep }`),
so the SDK waits for the host and for answers without using the CPU, on Windows too.

Values cross by copy (see luna's bridge guide): a LÖVE object (an Image, a Font) stays in the game, and only its
data travels.

## Layout

| File | What |
|---|---|
| `src/love_bridge.lua` | the luna side: LuaLS annotations of the API, `require("love_bridge")` |
| `src/love_bridge/engine.lua` | the engine side: `luna.expose` of LÖVE's functions, loaded by `luna.use` |
| `docs/API.md` | the API, module by module |
| `scripts/` | `luna task engine`: downloads the pinned LÖVE |
| `scripts/game.lua` | test helper: runs a LÖVE game beside `luna bridge serve` |
| `tests/engine_test.lua` | runs the real LÖVE headless with `luna bridge serve` |
| `tests/display_test.lua` | the same with window, graphics, keyboard, mouse, audio, under xvfb |

That is the contract of a bridge package (luna's `internals/specs/luna-bridge.md`): the engine side of a module `m` is
`m/engine.lua`.

## Tests

The tests run the real LÖVE, headless (`conf.lua` turns off every module that needs a display or a sound card, and
the game quits with `love.event.quit`), with `luna bridge serve` beside it:

```sh
luna task engine     # downloads the pinned LÖVE into build/engine/ (once)
luna test            # or: luna task check (fmt + lint + test)
```

`luna task engine` fetches the official release for this system named in `scripts/pin.lua` (URL and sha256 per system), checks the hash before
it trusts anything, and unpacks the AppImage with its own `--appimage-extract` (no FUSE needed; the zips of macOS and Windows with `@std.archive`) into a new directory
under `build/engine/`. Without it the test is skipped, with the reason; it is skipped too when this machine cannot
start LÖVE. The test checks calls both ways: the game calling luna (`luna.std`, `luna.call`, `luna.async`) and luna
calling LÖVE through this package (system, filesystem, timer, a raised error).

`tests/display_test.lua` runs LÖVE **with** a window, graphics, keyboard, mouse and audio, and calls every function
of those modules from the luna side (colors and line width round trip, window mode/title/fullscreen, key repeat,
scancodes, mouse position and visibility, the drawing primitives, audio volume). It starts LÖVE through
`xvfb-run -a` (a virtual X screen, software rendering; audio on OpenAL's null device), so no display or sound card is
needed, only the `xvfb` package (`apt install xvfb`). Without `xvfb-run` it is skipped, with the reason, and
`luna task check` still passes. Nothing else to set: `luna test` runs it like the rest.

## License

MPL-2.0.
