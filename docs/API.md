# love_bridge API

Luna-side code: `local love = require("love_bridge")`. Every function runs inside LÖVE (LÖVE 11.x) and its result
comes back by copy. A function whose LÖVE module is disabled (see `conf.lua`) is not offered; calling it fails.
Anything not listed here: `love.call("module.function", ...)`.

## Engine side (`src/love_bridge/engine.lua`)

| Function | What |
|---|---|
| `install(love?)` | Offers every function below through `luna.expose` (`love.<module>.<name>`), plus `love.call`. Returns the names offered (`"love.window.getMode"`...). Call once in `love.load`. Raises if `love` is not there. |

`love.call(name, ...)` calls any LÖVE function by dotted name (`"graphics.newFont"` or `"love.graphics.newFont"`);
an unknown name raises `LÖVE has no function <name>`. LÖVE objects (Image, Font...) cannot cross: only data does.

## graphics
`print(text, x?, y?)`, `getDimensions()`, `getWidth()`, `getHeight()`, `setColor(r, g, b, a?)`,
`setBackgroundColor(r, g, b, a?)`, `getColor()`, `getBackgroundColor()`, `rectangle(mode, x, y, w, h)`,
`circle(mode, x, y, r)`, `ellipse(mode, x, y, rx, ry)`, `polygon(mode, x1, y1, ...)`, `line(x1, y1, ...)`,
`points(x1, y1, ...)`, `setLineWidth(w)`, `getLineWidth()`.
Drawing functions only make sense inside `love.draw`.

## window
`getMode()` (width, height, flags), `setMode(w, h, flags?)`, `setTitle(t)`, `getTitle()`,
`getDesktopDimensions(display?)`, `getFullscreen()`, `setFullscreen(fullscreen, fstype?)`, `hasFocus()`,
`getDPIScale()`.

## timer
`getFPS()`, `getTime()`, `getDelta()`, `getAverageDelta()`, `sleep(seconds)`.

## keyboard
`isDown(...)`, `isScancodeDown(...)`, `hasKeyRepeat()`, `setKeyRepeat(enable)`, `getKeyFromScancode(sc)`,
`getScancodeFromKey(key)`.

## mouse
`getPosition()`, `getX()`, `getY()`, `setPosition(x, y)`, `isDown(...)`, `isVisible()`, `setVisible(v)`.

## filesystem
`getSaveDirectory()`, `getIdentity()`, `read(name)` (data or nil, error), `write(name, data)`,
`append(name, data)`, `remove(name)`, `createDirectory(name)`, `getDirectoryItems(dir)`, `getInfo(path)`
(table or nil).

## system
`getOS()`, `getProcessorCount()`, `getClipboardText()`, `setClipboardText(text)`, `openURL(url)`,
`getPowerInfo()`.

## audio
`getVolume()`, `setVolume(v)`, `getActiveSourceCount()`, `stop()`, `pause()`.

## event
`quit(status?)`.

## Callbacks
LÖVE callbacks (`love.load`, `love.update`, `love.draw`, `love.keypressed`...) belong to the game, which
defines them; the bridge is call-based (luna calls LÖVE), so callbacks are not forwarded. Poll with
`keyboard.isDown` / `mouse.*` or have the game call `luna.call(...)` from its callbacks.
