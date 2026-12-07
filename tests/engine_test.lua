-- love_bridge against the real LÖVE: the engine runs headless (no window, no graphics, no audio: nothing needs a
-- display) with `luna bridge serve` beside it, and calls go both ways. `luna task engine` downloads the pinned
-- LÖVE first (scripts/pin.lua); without it, or when it cannot start here, the test is skipped with the reason.
package.path = "scripts/?.lua;" .. package.path
local env = require("@std.env")
local fs = require("@std.fs")
local pin = require("pin")
local process = require("@std.process")
local test = require("@std.test")
local time = require("@std.time")

local root = assert(env.cwd())
local luna = assert(env.executable())
local love = root .. "/" .. pin.dir .. "/" .. pin.binary
local libs = root .. "/" .. pin.dir .. "/" .. pin.libs

---Why LÖVE cannot run here, or nil.
local function unavailable()
  if not fs.is_file(love) then return "LÖVE " .. pin.version .. " is not downloaded: run `luna task engine`" end
  local probe = process.run({ love, "--version" }, { clear_env = true, env = { LD_LIBRARY_PATH = libs }, timeout = 30 })
  if not probe or not probe.ok then
    return "LÖVE does not start on this machine: " .. tostring(probe and probe.stderr or "no result")
  end
end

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

---Waits until `fn()` is true, for up to `seconds`.
local function wait(fn, what, seconds)
  local deadline = time.monotonic() + seconds
  while time.monotonic() < deadline do
    local value = fn()
    if value then return value end
    time.sleep(0.05)
  end
  error("timed out waiting for " .. what)
end

local function write(path, text) assert(fs.write(path, text, { parents = true })) end

local function run_game()
  local project = assert(fs.realpath(assert(fs.temp_dir({ prefix = "love_bridge-" }))))
  local base = {
    LUNA_CACHE_DIR = project .. "/cache",
    XDG_RUNTIME_DIR = project .. "/run",
    HOME = project .. "/home",
    XDG_DATA_HOME = project .. "/data",
    LUNA_LANG = "en",
  }
  assert(fs.mkdir(project .. "/run", { parents = true, mode = "700" }))
  local init = assert(process.run({ luna, "bridge", "init", project }, { clear_env = true, env = base, timeout = 60 }))
  assert(init.ok, init.stderr)
  -- the package, laid out as `luna bridge add` leaves it: the luna side as a module, the engine side in the mirror
  write(project .. "/bridge/love_bridge.lua", assert(fs.read(root .. "/src/love_bridge.lua")))
  write(project .. "/.luna/deps/github.com%2Flunaboxhq%2Flove_bridge/love_bridge/engine.lua",
    assert(fs.read(root .. "/src/love_bridge/engine.lua")))
  write(project .. "/bridge/ui.lua", UI)
  write(project .. "/conf.lua", CONF)
  write(project .. "/main.lua", MAIN)
  local host = assert(process.spawn({ luna, "bridge", "serve" }, {
    cwd = project, clear_env = true, env = base, stdin = "null", stdout = "pipe", stderr = "stdout", group = true,
  }))
  local ok, result = pcall(function()
    wait(function()
      for _, name in ipairs(fs.list(project .. "/run") or {}) do
        if fs.exists(project .. "/run/" .. name .. "/token") then return true end
      end
    end, "the host to serve", 30)
    local vars = { LD_LIBRARY_PATH = libs }
    for name, value in pairs(base) do vars[name] = value end
    return assert(process.run({ love, project }, { cwd = project, clear_env = true, env = vars, timeout = 90 }))
  end)
  pcall(function() host:kill("KILL") end)
  pcall(function() host:wait() end)
  assert(fs.remove(project, { recursive = true }))
  if not ok then error(result, 0) end
  return result
end

local reason = unavailable()
if reason then
  test.skip("LÖVE runs the bridge package, both ways (skipped: " .. reason .. ")")
else
  test("LÖVE runs the bridge package, both ways", function()
    local result = run_game()
    test.eq(result.code, 0, result.stdout .. result.stderr)
    local seen = {}
    for line in result.stdout:gmatch("[^\n]+") do
      local name, value = line:match("^@\t([^\t]+)\t?(.*)$")
      if name then seen[name] = value end
    end
    test.ok(seen.offered:find("love.filesystem.write", 1, true), result.stdout)
    test.ok(seen.offered:find("love.event.quit", 1, true))
    test.eq(seen.json, '{"a":1}')
    test.eq(seen.trim, "hi")
    test.eq(seen.os, "Linux")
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
    test.eq(seen.async, "Linux")
  end)
end
