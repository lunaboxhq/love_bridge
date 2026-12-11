-- love_bridge's engine side: runs inside LÖVE, loaded by `luna.use("github.com/lunaboxhq/love_bridge/love_bridge")`.
-- It is core Lua (LuaJIT in LÖVE). `install(love)` offers LÖVE's API to the luna side through `luna.expose`, so
-- luna-side code calls `require("love_bridge").window.getMode()` (see src/love_bridge.lua for the names).
-- Call it once, in love.load; `luna.update()` belongs in love.update.
local luna = ...

-- The functions offered by name, as `love.<name>`. A name whose LÖVE module is off (no window in a headless
-- game) is skipped.
local NAMES = {
  "graphics.print", "graphics.getDimensions", "graphics.getWidth", "graphics.getHeight", "graphics.setColor",
  "graphics.setBackgroundColor", "graphics.rectangle", "graphics.circle", "graphics.line",
  "graphics.ellipse", "graphics.polygon", "graphics.points", "graphics.getColor", "graphics.getBackgroundColor",
  "graphics.setLineWidth", "graphics.getLineWidth",
  "window.getMode", "window.setMode", "window.setTitle", "window.getTitle", "window.getDesktopDimensions",
  "window.getFullscreen", "window.setFullscreen", "window.hasFocus", "window.getDPIScale",
  "timer.getFPS", "timer.getTime", "timer.getDelta", "timer.getAverageDelta", "timer.sleep",
  "keyboard.isDown", "keyboard.isScancodeDown", "keyboard.hasKeyRepeat", "keyboard.setKeyRepeat",
  "keyboard.getKeyFromScancode", "keyboard.getScancodeFromKey",
  "mouse.getPosition", "mouse.isDown", "mouse.getX", "mouse.getY", "mouse.setPosition", "mouse.isVisible",
  "mouse.setVisible",
  "filesystem.getSaveDirectory", "filesystem.read", "filesystem.write", "filesystem.getInfo",
  "filesystem.append", "filesystem.remove", "filesystem.createDirectory", "filesystem.getDirectoryItems",
  "filesystem.getIdentity",
  "system.getOS", "system.getProcessorCount", "system.getClipboardText", "system.setClipboardText",
  "system.openURL", "system.getPowerInfo",
  "audio.getVolume", "audio.setVolume", "audio.getActiveSourceCount", "audio.stop", "audio.pause",
  "event.quit",
}

-- The function of LÖVE at "window.getMode", or nil.
local function lookup(love, name)
  local value = love
  for part in name:gmatch("[^.]+") do
    if type(value) ~= "table" then return nil end
    value = value[part]
  end
  return type(value) == "function" and value or nil
end

local M = {}

--- Offers LÖVE's functions to the luna side. Returns the names offered.
---@param love? table LÖVE's `love` table (default: the global)
---@return string[]
function M.install(love)
  love = love or rawget(_G, "love")
  assert(love, "love_bridge: LÖVE's table `love` is not there yet (call install from love.load)")
  -- The SDK waits (for the host to start, for an answer) with LÖVE's own sleep: it uses no CPU on any system, and
  -- on Windows plain Lua has nothing else to wait with.
  if type(love.timer) == "table" and type(love.timer.sleep) == "function" then
    luna.config({ sleep = love.timer.sleep })
  end
  local offered = {}
  for _, name in ipairs(NAMES) do
    local fn = lookup(love, name)
    if fn then
      luna.expose("love." .. name, fn)
      offered[#offered + 1] = "love." .. name
    end
  end
  -- Anything else: require("love_bridge").call("graphics.newFont", ...) reaches any function by name.
  luna.expose("love.call", function(name, ...)
    local fn = lookup(love, (tostring(name):gsub("^love%.", "")))
    if not fn then error("LÖVE has no function " .. tostring(name), 0) end
    return fn(...)
  end)
  return offered
end

return M
