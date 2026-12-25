-- Monitor Configuration
-- Optional overrides: IZANAGI_PRIMARY_OUTPUT, IZANAGI_PRIMARY_MODE, IZANAGI_PRIMARY_SCALE.
local primary = os.getenv("IZANAGI_PRIMARY_OUTPUT") or "eDP-1"
local mode = os.getenv("IZANAGI_PRIMARY_MODE") or "1920x1080@144"
local scale = tonumber(os.getenv("IZANAGI_PRIMARY_SCALE") or "1") or 1

if primary ~= "" then
    hl.monitor({
        output   = primary,
        mode     = (mode ~= "") and mode or "preferred",
        position = "auto",
        scale    = scale,
    })
end

-- Fallback for any external monitor
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
