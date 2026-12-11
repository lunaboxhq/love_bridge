-- `luna task engine`: downloads LÖVE (pinned in scripts/pin.lua by URL and sha256), checks the hash and unpacks it
-- into a new directory under build/engine/ (gitignored). On Linux the AppImage is unpacked by itself
-- (`--appimage-extract`), which needs no FUSE; the zips of macOS and Windows are unpacked by @std.archive, which
-- cannot write outside the directory. Nothing downloaded is trusted before its hash matches, and nothing is run
-- from the project's directory.
package.path = "scripts/?.lua;" .. package.path
local archive = require("@std.archive")
local crypto = require("@std.crypto")
local env = require("@std.env")
local fs = require("@std.fs")
local http = require("@std.http.client")
local pin = require("pin")
local process = require("@std.process")

local system = pin.systems[env.os]
if not system then error("engine: no LÖVE " .. pin.version .. " is pinned for " .. env.os, 0) end

local root = assert(env.cwd())
local target = root .. "/" .. pin.dir
local stamp = target .. "/ok"

if fs.read(stamp) == system.sha256 .. "\n" and fs.is_file(target .. "/" .. system.binary) then
  print(("%s %s is already in %s"):format(pin.name, pin.version, pin.dir))
  return
end

-- A new, empty directory of its own.
if fs.exists(target) then assert(fs.remove(target, { recursive = true })) end
assert(fs.mkdir(target, { parents = true }))

print("downloading " .. system.url)
local response, message = http.fetch(system.url, { timeout = 300 })
if not response then error("engine: " .. tostring(message), 0) end
if not response.ok then error(("engine: %s answered %d"):format(system.url, response.status), 0) end
local data = assert(response:body())
local digest = crypto.hash("sha256", data)
if digest ~= system.sha256 then
  assert(fs.remove(target, { recursive = true }))
  error(("engine: sha256 mismatch: expected %s, got %s"):format(system.sha256, digest), 0)
end
local appimage = target .. "/" .. system.file
assert(fs.write(appimage, data, { mode = "755" }))

if system.unpack == "appimage" then
  -- Unpack with the AppImage's own option, in the new directory, with an empty environment.
  local result = assert(process.run({ appimage, "--appimage-extract" }, { cwd = target, clear_env = true, timeout = 300 }))
  if not result.ok then error("engine: could not unpack the AppImage: " .. result.stderr, 0) end
else
  assert(archive.extract(appimage, target))
end
if not fs.is_file(target .. "/" .. system.binary) then error("engine: " .. system.binary .. " is not in the AppImage", 0) end
assert(fs.write(stamp, system.sha256 .. "\n"))
print(("%s %s is ready in %s"):format(pin.name, pin.version, pin.dir))
