-- `luna task engine`: downloads LÖVE (pinned in scripts/pin.lua by URL and sha256), checks the hash and unpacks it
-- into a new directory under build/engine/ (gitignored). The AppImage is unpacked by itself
-- (`--appimage-extract`), which needs no FUSE. Nothing downloaded is trusted before its hash matches, and nothing
-- is run from the project's directory.
package.path = "scripts/?.lua;" .. package.path
local crypto = require("@std.crypto")
local env = require("@std.env")
local fs = require("@std.fs")
local http = require("@std.http.client")
local pin = require("pin")
local process = require("@std.process")

local root = assert(env.cwd())
local target = root .. "/" .. pin.dir
local stamp = target .. "/ok"

if fs.read(stamp) == pin.sha256 .. "\n" and fs.is_file(target .. "/" .. pin.binary) then
  print(("%s %s is already in %s"):format(pin.name, pin.version, pin.dir))
  return
end

-- A new, empty directory of its own.
if fs.exists(target) then assert(fs.remove(target, { recursive = true })) end
assert(fs.mkdir(target, { parents = true }))

print("downloading " .. pin.url)
local response, message = http.fetch(pin.url, { timeout = 300 })
if not response then error("engine: " .. tostring(message), 0) end
if not response.ok then error(("engine: %s answered %d"):format(pin.url, response.status), 0) end
local data = assert(response:body())
local digest = crypto.hash("sha256", data)
if digest ~= pin.sha256 then
  assert(fs.remove(target, { recursive = true }))
  error(("engine: sha256 mismatch: expected %s, got %s"):format(pin.sha256, digest), 0)
end
local appimage = target .. "/" .. pin.file
assert(fs.write(appimage, data, { mode = "755" }))

-- Unpack with the AppImage's own option, in the new directory, with an empty environment.
local result = assert(process.run({ appimage, "--appimage-extract" }, { cwd = target, clear_env = true, timeout = 300 }))
if not result.ok then error("engine: could not unpack the AppImage: " .. result.stderr, 0) end
if not fs.is_file(target .. "/" .. pin.binary) then error("engine: " .. pin.binary .. " is not in the AppImage", 0) end
assert(fs.write(stamp, pin.sha256 .. "\n"))
print(("%s %s is ready in %s"):format(pin.name, pin.version, pin.dir))
