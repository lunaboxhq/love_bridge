-- The engine this package is tested against: pinned by URL and sha256 (the release's own file, never "latest").
return {
  name = "love",
  version = "11.5",
  url = "https://github.com/love2d/love/releases/download/11.5/love-11.5-x86_64.AppImage",
  sha256 = "65a673406431eff7167a15a032bf7a2e4ba50108e091eb7b176465831f9b5e00",
  file = "love-11.5-x86_64.AppImage",
  -- where the test finds LÖVE, under the project's build/ directory (gitignored)
  dir = "build/engine/love-11.5",
  binary = "squashfs-root/bin/love",
  libs = "squashfs-root/lib",
}
