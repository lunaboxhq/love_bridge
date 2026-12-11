-- love_bridge against the real LÖVE: the engine runs headless (no window, no graphics, no audio: nothing needs a
-- display) with `luna bridge serve` beside it, and calls go both ways. `luna task engine` downloads the pinned
-- LÖVE first (scripts/pin.lua); without it, or when it cannot start here, the test is skipped with the reason.
package.path = "scripts/?.lua;" .. package.path
local game = require("game")
local test = require("@std.test")

-- What LÖVE runs: no modules that need a display or a sound card.
local CONF = [[
function love.conf(t)
  t.identity = "love_bridge_test"
  t.console = false
  t.window = nil
  for _, name in ipairs({ "window", "graphics", "audio", "sound", "joystick", "touch", "video", "font", "image",
    "mouse", "keyboard", "physics", "thread" }) do
    t.modules[name] = false
  end
end
]]

-- The game: the SDK through the bridge package, in both directions.
local MAIN = [[
local luna = require("luna")
luna.config{ server = "attach", timeout = 30 }
local job

local function say(name, ...)
  local parts = { "@", name }
  for index = 1, select("#", ...) do parts[#parts + 1] = tostring((select(index, ...))) end
  print(table.concat(parts, "\t"))
end

function love.load()
  local bridge = luna.use("github.com/lunaboxhq/love_bridge/love_bridge")
  local offered = bridge.install(love)
  table.sort(offered)
  say("offered", table.concat(offered, ","))
  -- engine -> luna: @std through the SDK
  say("json", luna.std.json.encode({ a = 1 }))
  say("trim", luna.std.text.trim("  hi  "))
  -- luna -> engine: luna-side code calls LÖVE through require("love_bridge")
  say("os", luna.call("ui.os"))
  say("write", luna.call("ui.write", "note.txt", "from luna"))
  say("read", luna.call("ui.read", "note.txt"))
  say("size", luna.call("ui.size", "note.txt"))
  say("time", luna.call("ui.time") > 0)
  say("cpus", luna.call("ui.cpus") >= 1)
  say("bad", luna.call("ui.bad"))
  say("engine_sees", (love.filesystem.read("note.txt")))
  say("append", luna.call("ui.append", "note.txt", "!"))
  say("appended", luna.call("ui.read", "note.txt"))
  say("mkdir", luna.call("ui.mkdir", "saves"))
  say("items", luna.call("ui.items"))
  say("remove", luna.call("ui.remove", "note.txt"))
  say("gone", luna.call("ui.exists", "note.txt"))
  say("identity", luna.call("ui.identity"))
  say("avg", luna.call("ui.average") >= 0)
  job = luna.async("ui.os")
end

function love.update()
  luna.update()
  if job and job:done() then
    say("async", job:result())
    luna.close()
    love.event.quit(0)
  end
end
]]

-- What the host runs for the game: luna-side code written against the package's annotations.
local UI = [[
local love = require("love_bridge")
local M = {}
function M.os() return love.system.getOS() end
function M.write(name, data) return love.filesystem.write(name, data) end
function M.read(name) return (love.filesystem.read(name)) end
function M.size(name) return love.filesystem.getInfo(name).size end
function M.time() return love.call("timer.getTime") end
function M.cpus() return love.system.getProcessorCount() end
function M.append(name, data) return love.filesystem.append(name, data) end
function M.mkdir(name) return love.filesystem.createDirectory(name) end
function M.items() return table.concat(love.filesystem.getDirectoryItems(""), ",") end
function M.remove(name) return love.filesystem.remove(name) end
function M.exists(name) return love.filesystem.getInfo(name) ~= nil end
function M.identity() return love.filesystem.getIdentity() end
function M.average() return love.timer.getAverageDelta() end
function M.bad()
  local ok, message = pcall(love.call, "nothing.here")
  return ok, message
end
return M
]]

local reason = game.unavailable()
if reason then
  test.skip("LÖVE runs the bridge package, both ways (skipped: " .. reason .. ")")
else
  test("LÖVE runs the bridge package, both ways", function()
    local result = game.run({ conf = CONF, main = MAIN, ui = UI })
    test.eq(result.code, 0, result.stdout .. result.stderr)
    local seen = game.parse(result.stdout)
    test.ok(seen.offered:find("love.filesystem.write", 1, true), result.stdout)
    test.ok(seen.offered:find("love.event.quit", 1, true))
    test.eq(seen.json, '{"a":1}')
    test.eq(seen.trim, "hi")
    test.eq(seen.os, game.system.os_name)
    test.eq(seen.write, "true")
    test.eq(seen.read, "from luna")
    test.eq(seen.size, "9")
    test.eq(seen.time, "true")
    test.eq(seen.cpus, "true")
    test.ok(seen.bad:find("LÖVE has no function nothing.here", 1, true), seen.bad)
    test.eq(seen.append, "true")
    test.eq(seen.appended, "from luna!")
    test.eq(seen.mkdir, "true")
    test.ok(seen.items:find("note.txt", 1, true), seen.items)
    test.ok(seen.items:find("saves", 1, true), seen.items)
    test.eq(seen.remove, "true")
    test.eq(seen.gone, "false")
    test.eq(seen.identity, "love_bridge_test")
    test.eq(seen.avg, "true")
    test.ok(seen.offered:find("love.filesystem.append", 1, true))
    test.ok(not seen.offered:find("love.mouse.", 1, true), "mouse is off in the headless game")
    test.eq(seen.engine_sees, "from luna")
    test.eq(seen.async, game.system.os_name)
  end)
end
