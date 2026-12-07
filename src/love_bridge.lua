-- love_bridge: LÖVE's API for luna-side code (`luna bridge`). The functions are the engine's: they run inside LÖVE
-- and their results come back (the engine side, src/love_bridge/engine.lua, offers them).
--
--     local love = require("love_bridge")
--     local width, height = love.window.getMode()
--
-- In the game, once: `luna.use("github.com/lunaboxhq/love_bridge/love_bridge").install(love)`.
local bridge = require("@std.bridge")

---@class love_bridge.graphics
---@field print fun(text: string, x?: number, y?: number)
---@field getDimensions fun(): number, number
---@field getWidth fun(): number
---@field getHeight fun(): number
---@field setColor fun(r: number, g: number, b: number, a?: number)
---@field setBackgroundColor fun(r: number, g: number, b: number, a?: number)
---@field rectangle fun(mode: string, x: number, y: number, width: number, height: number)
---@field circle fun(mode: string, x: number, y: number, radius: number)
---@field line fun(...: number)
---@field ellipse fun(mode: string, x: number, y: number, radiusx: number, radiusy: number)
---@field polygon fun(mode: string, ...: number) x1, y1, x2, y2, ... (at least three vertices)
---@field points fun(...: number) x1, y1, x2, y2, ...
---@field getColor fun(): number, number, number, number
---@field getBackgroundColor fun(): number, number, number, number
---@field setLineWidth fun(width: number)
---@field getLineWidth fun(): number

---@class love_bridge.window
---@field getMode fun(): number, number, table
---@field setMode fun(width: number, height: number, flags?: table): boolean
---@field setTitle fun(title: string)
---@field getTitle fun(): string
---@field getDesktopDimensions fun(display?: number): number, number
---@field getFullscreen fun(): boolean, string
---@field setFullscreen fun(fullscreen: boolean, fstype?: string): boolean
---@field hasFocus fun(): boolean
---@field getDPIScale fun(): number

---@class love_bridge.timer
---@field getFPS fun(): number
---@field getTime fun(): number
---@field getDelta fun(): number
---@field getAverageDelta fun(): number
---@field sleep fun(seconds: number)

---@class love_bridge.filesystem
---@field getSaveDirectory fun(): string
---@field read fun(name: string): string?, string?
---@field write fun(name: string, data: string): boolean, string?
---@field getInfo fun(path: string): table?
---@field append fun(name: string, data: string): boolean, string?
---@field remove fun(name: string): boolean, string?
---@field createDirectory fun(name: string): boolean
---@field getDirectoryItems fun(dir: string): string[]
---@field getIdentity fun(): string

---@class love_bridge.system
---@field getOS fun(): string
---@field getProcessorCount fun(): number
---@field getClipboardText fun(): string
---@field setClipboardText fun(text: string)
---@field openURL fun(url: string): boolean
---@field getPowerInfo fun(): string, number?, number?

---@class love_bridge.audio
---@field getVolume fun(): number
---@field setVolume fun(volume: number)
---@field getActiveSourceCount fun(): number
---@field stop fun()
---@field pause fun()

---@class love_bridge.keyboard
---@field isDown fun(...: string): boolean
---@field isScancodeDown fun(...: string): boolean
---@field hasKeyRepeat fun(): boolean
---@field setKeyRepeat fun(enable: boolean)
---@field getKeyFromScancode fun(scancode: string): string
---@field getScancodeFromKey fun(key: string): string

---@class love_bridge.mouse
---@field getPosition fun(): number, number
---@field getX fun(): number
---@field getY fun(): number
---@field setPosition fun(x: number, y: number)
---@field isDown fun(...: number): boolean
---@field isVisible fun(): boolean
---@field setVisible fun(visible: boolean)

---@class love_bridge.event
---@field quit fun(status?: number)

---@class love_bridge.love
---@field graphics love_bridge.graphics
---@field window love_bridge.window
---@field timer love_bridge.timer
---@field filesystem love_bridge.filesystem
---@field system love_bridge.system
---@field event love_bridge.event
---@field audio love_bridge.audio
---@field keyboard love_bridge.keyboard
---@field mouse love_bridge.mouse
---@field call fun(name: string, ...: any): any reaches any other function of `love` by its dotted name

---@type love_bridge.love
local love = bridge.engine.love

return love
