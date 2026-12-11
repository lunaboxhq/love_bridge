-- The engine this package is tested against: LÖVE 11.5's official builds, pinned by URL and sha256 (the release's
-- own files, never "latest"). `systems` has one entry per operating system (`@std.env.os`): the file to download,
-- how to unpack it and where the test finds LÖVE inside it.
local base = "https://github.com/love2d/love/releases/download/11.5/"
return {
  name = "love",
  version = "11.5",
  -- where the test finds LÖVE, under the project's build/ directory (gitignored)
  dir = "build/engine/love-11.5",
  systems = {
    linux = {
      url = base .. "love-11.5-x86_64.AppImage",
      sha256 = "65a673406431eff7167a15a032bf7a2e4ba50108e091eb7b176465831f9b5e00",
      file = "love-11.5-x86_64.AppImage",
      unpack = "appimage",
      binary = "squashfs-root/bin/love",
      libs = "squashfs-root/lib",
      os_name = "Linux", -- what love.system.getOS() answers
    },
    macos = {
      url = base .. "love-11.5-macos.zip",
      sha256 = "6795bb3a1656af6a2fdfe741e150787b481886d3a280327a261a3fdded586913",
      file = "love-11.5-macos.zip",
      unpack = "zip",
      binary = "love.app/Contents/MacOS/love",
      os_name = "OS X",
    },
    windows = {
      url = base .. "love-11.5-win64.zip",
      sha256 = "ba6e56be2685e53c817749c4a5007f51137136fe5a3ab64920508babc2e74369",
      file = "love-11.5-win64.zip",
      unpack = "zip",
      -- the console build of LÖVE: the same program, with stdout
      binary = "love-11.5-win64/lovec.exe",
      os_name = "Windows",
    },
  },
}
