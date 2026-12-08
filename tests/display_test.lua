-- love_bridge against the real LÖVE with a window: window, graphics, keyboard, mouse (and audio, on SDL's dummy
-- driver) are on, under a virtual screen. The test starts LÖVE through `xvfb-run -a` (Xvfb, no real display needed);
-- without xvfb-run or Xvfb it is skipped with the reason, as it is without the engine, so `luna task check` still
-- passes on a machine with no X. Audio needs no sound card: ALSOFT_DRIVERS=null (OpenAL's null device) and SDL_AUDIODRIVER=dummy.
package.path = "scripts/?.lua;" .. package.path
local env = require("@std.env")
local game = require("game")
local process = require("@std.process")
local test = require("@std.test")

local PATH = env.get("PATH") or "/usr/bin:/bin"
local WRAP = { "xvfb-run", "-a", "-s", "-screen 0 1024x768x24" }
local VARS = { PATH = PATH, ALSOFT_DRIVERS = "null", SDL_AUDIODRIVER = "dummy", LIBGL_ALWAYS_SOFTWARE = "1" }

---Why a virtual screen is not available here, or nil.
local function no_screen()
  local probe = process.run({ "xvfb-run", "-a", "sh", "-c", "echo $DISPLAY" }, {
    clear_env = true, env = { PATH = PATH }, timeout = 60,
  })
  if not probe then return "xvfb-run is not installed (install xvfb to run the graphics tests)" end
  if not probe.ok then return "xvfb-run cannot start a virtual screen: " .. probe.stderr end
end

local CONF = [[
function love.conf(t)
  t.identity = "love_bridge_display_test"
  t.console = false
  t.window.title = "love_bridge"
  t.window.width = 320
  t.window.height = 240
  t.window.vsync = 0
  for _, name in ipairs({ "joystick", "touch", "video", "physics", "thread" }) do t.modules[name] = false end
end
]]

local MAIN = [[
local luna = require("luna")
luna.config{ server = "attach", timeout = 30 }
local frames = 0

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
end

function love.draw()
  love.graphics.print("frame " .. frames, 10, 10)
end

function love.update()
  luna.update()
  frames = frames + 1
  if frames == 3 then
    for _, name in ipairs({ "graphics", "window", "keyboard", "mouse", "audio" }) do
      say(name, luna.call("ui." .. name))
    end
    luna.close()
    love.event.quit(0)
  end
end
]]

-- Each function returns one line: its results, joined, for the test to compare.
local UI = [[
local love = require("love_bridge")
local M = {}

local function join(...)
  local parts = {}
  for index = 1, select("#", ...) do parts[#parts + 1] = tostring((select(index, ...))) end
  return table.concat(parts, ",")
end

local function near(a, b) return math.abs(a - b) < 0.01 end

function M.graphics()
  local out = {}
  local function check(name, ok) out[#out + 1] = name .. "=" .. tostring(ok and true or false) end
  local w, h = love.graphics.getDimensions()
  check("dimensions", w == 320 and h == 240 and love.graphics.getWidth() == 320 and love.graphics.getHeight() == 240)
  love.graphics.setColor(0.25, 0.5, 0.75, 0.5)
  local r, g, b, a = love.graphics.getColor()
  check("color", near(r, 0.25) and near(g, 0.5) and near(b, 0.75) and near(a, 0.5))
  love.graphics.setColor(1, 0, 0)
  local _, _, _, a2 = love.graphics.getColor()
  check("color_alpha_default", near(a2, 1))
  love.graphics.setBackgroundColor(0.1, 0.2, 0.3, 1)
  local br, bg, bb, ba = love.graphics.getBackgroundColor()
  check("background", near(br, 0.1) and near(bg, 0.2) and near(bb, 0.3) and near(ba, 1))
  love.graphics.setLineWidth(3)
  check("line_width", love.graphics.getLineWidth() == 3)
  love.graphics.print("hello", 5, 5)
  love.graphics.rectangle("fill", 10, 10, 20, 20)
  love.graphics.rectangle("line", 10, 10, 20, 20)
  love.graphics.circle("fill", 50, 50, 10)
  love.graphics.ellipse("line", 80, 50, 12, 6)
  love.graphics.line(0, 0, 100, 100, 200, 50)
  love.graphics.polygon("fill", 10, 100, 40, 100, 25, 130)
  love.graphics.points(1, 1, 2, 2, 3, 3)
  check("drawn", true)
  return table.concat(out, ";")
end

function M.window()
  local out = {}
  local function check(name, ok) out[#out + 1] = name .. "=" .. tostring(ok and true or false) end
  love.window.setTitle("bridge title")
  check("title", love.window.getTitle() == "bridge title")
  local w, h, flags = love.window.getMode()
  check("mode", w == 320 and h == 240 and type(flags) == "table" and flags.fullscreen == false)
  check("set_mode", love.window.setMode(400, 300, { resizable = false }) == true)
  w, h = love.window.getMode()
  check("mode_after", w == 400 and h == 300)
  local dw, dh = love.window.getDesktopDimensions()
  check("desktop", dw > 0 and dh > 0)
  local fs, kind = love.window.getFullscreen()
  check("fullscreen_off", fs == false and type(kind) == "string")
  check("set_fullscreen", love.window.setFullscreen(true, "desktop") == true)
  fs = love.window.getFullscreen()
  check("fullscreen_on", fs == true)
  check("fullscreen_back", love.window.setFullscreen(false) == true and love.window.getFullscreen() == false)
  check("focus", type(love.window.hasFocus()) == "boolean")
  check("dpi", love.window.getDPIScale() >= 1)
  return table.concat(out, ";")
end

function M.keyboard()
  local out = {}
  local function check(name, ok) out[#out + 1] = name .. "=" .. tostring(ok and true or false) end
  love.keyboard.setKeyRepeat(true)
  check("repeat_on", love.keyboard.hasKeyRepeat() == true)
  love.keyboard.setKeyRepeat(false)
  check("repeat_off", love.keyboard.hasKeyRepeat() == false)
  check("key_from_scancode", love.keyboard.getKeyFromScancode("a") == "a")
  check("scancode_from_key", love.keyboard.getScancodeFromKey("a") == "a")
  check("is_down", love.keyboard.isDown("a") == false and love.keyboard.isDown("a", "space") == false)
  check("is_scancode_down", love.keyboard.isScancodeDown("a") == false)
  return table.concat(out, ";")
end

function M.mouse()
  local out = {}
  local function check(name, ok) out[#out + 1] = name .. "=" .. tostring(ok and true or false) end
  love.mouse.setVisible(false)
  check("hidden", love.mouse.isVisible() == false)
  love.mouse.setVisible(true)
  check("visible", love.mouse.isVisible() == true)
  love.mouse.setPosition(100, 50)
  local x, y = love.mouse.getPosition()
  check("position", type(x) == "number" and type(y) == "number")
  check("x_y", love.mouse.getX() == x and love.mouse.getY() == y)
  check("is_down", love.mouse.isDown(1) == false and love.mouse.isDown(1, 2, 3) == false)
  out[#out + 1] = "pos=" .. join(x, y)
  return table.concat(out, ";")
end

function M.audio()
  local out = {}
  local function check(name, ok) out[#out + 1] = name .. "=" .. tostring(ok and true or false) end
  love.audio.setVolume(0.5)
  check("volume", near(love.audio.getVolume(), 0.5))
  check("sources", love.audio.getActiveSourceCount() == 0)
  love.audio.pause()
  love.audio.stop()
  check("pause_stop", true)
  return table.concat(out, ";")
end

return M
]]

---The "name=bool;..." line of a group as a table, plus the raw text.
local function checks(line)
  local result = {}
  for name, value in (line or ""):gmatch("([%w_]+)=([%w]+)") do result[name] = value end
  return result
end

local reason = game.unavailable() or no_screen()
if reason then
  test.skip("LÖVE with a window, graphics, keyboard, mouse and audio (skipped: " .. reason .. ")")
else
  test("LÖVE with a window, graphics, keyboard, mouse and audio", function()
    local result = game.run({ conf = CONF, main = MAIN, ui = UI }, { wrap = WRAP, env = VARS, timeout = 120 })
    test.eq(result.code, 0, result.stdout .. result.stderr)
    local seen = game.parse(result.stdout)
    for _, name in ipairs({ "graphics.setColor", "window.setFullscreen", "keyboard.setKeyRepeat", "mouse.setPosition",
      "audio.setVolume" }) do
      test.ok(seen.offered:find("love." .. name, 1, true), name .. " is offered: " .. result.stdout)
    end
    for _, group in ipairs({ "graphics", "window", "keyboard", "mouse", "audio" }) do
      test.ok(seen[group], group .. " reported nothing: " .. result.stdout .. result.stderr)
      for name, value in pairs(checks(seen[group])) do
        if name ~= "pos" then test.eq(value, "true", group .. "." .. name .. " in: " .. seen[group]) end
      end
    end
  end)
end
