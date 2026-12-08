-- Runs a LÖVE game against `luna bridge serve`, for the tests: a temporary project laid out as `luna bridge add`
-- leaves the package, the game (conf.lua, main.lua) and the luna side (bridge/ui.lua) written by the test.
local env = require("@std.env")
local fs = require("@std.fs")
local process = require("@std.process")
local time = require("@std.time")
local pin = require("pin")

local M = {}

local root = assert(env.cwd())
M.root = root
M.luna = assert(env.executable())
M.love = root .. "/" .. pin.dir .. "/" .. pin.binary
M.libs = root .. "/" .. pin.dir .. "/" .. pin.libs

---Why LÖVE cannot run here, or nil.
function M.unavailable()
  if not fs.is_file(M.love) then return "LÖVE " .. pin.version .. " is not downloaded: run `luna task engine`" end
  local probe = process.run({ M.love, "--version" }, {
    clear_env = true, env = { LD_LIBRARY_PATH = M.libs }, timeout = 30,
  })
  if not probe or not probe.ok then
    return "LÖVE does not start on this machine: " .. tostring(probe and probe.stderr or "no result")
  end
end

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

---Parses the `@\tname\tvalue` lines a game prints into a table.
function M.parse(stdout)
  local seen = {}
  for line in stdout:gmatch("[^\n]+") do
    local name, value = line:match("^@\t([^\t]+)\t?(.*)$")
    if name then seen[name] = value end
  end
  return seen
end

---Runs the game: `files` = { conf =, main =, ui = }; `opts.wrap` = a command prefix for LÖVE (xvfb-run...),
---`opts.env` = more variables for LÖVE. Returns the process result of LÖVE.
function M.run(files, opts)
  opts = opts or {}
  local project = assert(fs.realpath(assert(fs.temp_dir({ prefix = "love_bridge-" }))))
  local base = {
    LUNA_CACHE_DIR = project .. "/cache",
    XDG_RUNTIME_DIR = project .. "/run",
    HOME = project .. "/home",
    XDG_DATA_HOME = project .. "/data",
    LUNA_LANG = "en",
  }
  assert(fs.mkdir(project .. "/run", { parents = true, mode = "700" }))
  local init = assert(process.run({ M.luna, "bridge", "init", project }, { clear_env = true, env = base, timeout = 60 }))
  assert(init.ok, init.stderr)
  -- the package, laid out as `luna bridge add` leaves it: the luna side as a module, the engine side in the mirror
  write(project .. "/bridge/love_bridge.lua", assert(fs.read(root .. "/src/love_bridge.lua")))
  write(project .. "/.luna/deps/github.com%2Flunaboxhq%2Flove_bridge/love_bridge/engine.lua",
    assert(fs.read(root .. "/src/love_bridge/engine.lua")))
  write(project .. "/bridge/ui.lua", files.ui)
  write(project .. "/conf.lua", files.conf)
  write(project .. "/main.lua", files.main)
  local host = assert(process.spawn({ M.luna, "bridge", "serve" }, {
    cwd = project, clear_env = true, env = base, stdin = "null", stdout = "pipe", stderr = "stdout", group = true,
  }))
  local ok, result = pcall(function()
    wait(function()
      for _, name in ipairs(fs.list(project .. "/run") or {}) do
        if fs.exists(project .. "/run/" .. name .. "/token") then return true end
      end
    end, "the host to serve", 30)
    local vars = { LD_LIBRARY_PATH = M.libs }
    for name, value in pairs(base) do vars[name] = value end
    for name, value in pairs(opts.env or {}) do vars[name] = value end
    local command = {}
    for _, part in ipairs(opts.wrap or {}) do command[#command + 1] = part end
    command[#command + 1] = M.love
    command[#command + 1] = project
    return assert(process.run(command, { cwd = project, clear_env = true, env = vars, timeout = opts.timeout or 90 }))
  end)
  pcall(function() host:kill("KILL") end)
  pcall(function() host:wait() end)
  assert(fs.remove(project, { recursive = true }))
  if not ok then error(result, 0) end
  return result
end

return M
