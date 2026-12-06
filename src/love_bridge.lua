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

---@class love_bridge.window
---@field getMode fun(): number, number, table
---@field setMode fun(width: number, height: number, flags?: table): boolean
---@field setTitle fun(title: string)
---@field getTitle fun(): string
---@field getDesktopDimensions fun(display?: number): number, number

---@class love_bridge.timer
---@field getFPS fun(): number
---@field getTime fun(): number
---@field getDelta fun(): number

---@class love_bridge.filesystem
---@field getSaveDirectory fun(): string
---@field read fun(name: string): string?, string?
---@field write fun(name: string, data: string): boolean, string?
---@field getInfo fun(path: string): table?

---@class love_bridge.system
---@field getOS fun(): string
---@field getProcessorCount fun(): number
---@field getClipboardText fun(): string
---@field setClipboardText fun(text: string)

---@class love_bridge.event
---@field quit fun(status?: number)

---@class love_bridge.love
---@field graphics love_bridge.graphics
---@field window love_bridge.window
---@field timer love_bridge.timer
---@field filesystem love_bridge.filesystem
---@field system love_bridge.system
---@field event love_bridge.event
---@field keyboard {isDown: fun(...: string): boolean}
---@field mouse {getPosition: fun(): number, number, isDown: fun(button: number): boolean}
---@field call fun(name: string, ...: any): any reaches any other function of `love` by its dotted name

---@type love_bridge.love
local love = bridge.engine.love

return love
