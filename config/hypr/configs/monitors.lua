-- Monitor Configuration
-- Optional overrides: IZANAGI_PRIMARY_OUTPUT, IZANAGI_PRIMARY_MODE, IZANAGI_PRIMARY_SCALE.
-- Without an override Hyprland chooses preferred modes for every connected output.
local primary = os.getenv("IZANAGI_PRIMARY_OUTPUT")
local mode = os.getenv("IZANAGI_PRIMARY_MODE")
local scale = tonumber(os.getenv("IZANAGI_PRIMARY_SCALE") or "1") or 1

if primary and primary ~= "" then
    hl.monitor({
        output   = primary,
        mode     = (mode and mode ~= "") and mode or "preferred",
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
