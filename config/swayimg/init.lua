-- swayimg v5.7+ configuration (Izanagi)

-- General & image list defaults
swayimg.antialiasing = true
swayimg.exif_orientation = true
swayimg.imagelist.adjacent = true
swayimg.imagelist.order = "numeric"
swayimg.imagelist.fsmon = true
swayimg.viewer.loop = true
swayimg.text.visible = false

local function bind_viewer_nav(keys, dir)
  for _, key in ipairs(keys) do
    swayimg.viewer.on_key(key, function()
      swayimg.viewer.open(dir)
    end)
  end
end

-- Navigate previous/next image (arrows, vim, Space, 60% WASD)
bind_viewer_nav({ "Right", "l", "Space", "d" }, "next")
bind_viewer_nav({ "Left", "h", "a" }, "prev")

-- Zoom with W / S (60% keyboard friendly)
swayimg.viewer.on_key("w", function()
  swayimg.viewer.scale = swayimg.viewer.scale * 1.1
end)

swayimg.viewer.on_key("s", function()
  swayimg.viewer.scale = swayimg.viewer.scale * 0.9
end)

-- Gallery WASD navigation
local gallery_nav = { a = "left", d = "right", w = "up", s = "down" }
for key, dir in pairs(gallery_nav) do
  swayimg.gallery.on_key(key, function()
    swayimg.gallery.select(dir)
  end)
end
