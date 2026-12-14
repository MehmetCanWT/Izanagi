--!nonstrict
-- Izanagi Brightness + Blue Light Filter bar widget.
--
-- Left click  -> toggles the attached Brightness & Blue Light Filter panel
-- Right click -> toggles the Blue Light Filter (night light) immediately
-- Scroll      -> adjusts screen brightness by 5%

local PANEL_ID = "izanagi/desktop:brightness-panel"
local BACKLIGHT_ROOT = "/sys/class/backlight"

local backlightDir = nil
local brightnessPct = nil
local nlState = noctalia.nightlight and noctalia.nightlight.state() or {
  enabled = false,
  force = false,
  active = false,
  currentTemperature = -1,
  nightTemperature = 4000,
  temperatureOverride = -1,
}

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function findBacklightDir()
  if backlightDir then
    return backlightDir
  end
  local entries = noctalia.listDir(BACKLIGHT_ROOT)
  if type(entries) ~= "table" then
    return nil
  end
  for _, entry in ipairs(entries) do
    local name = type(entry) == "table" and entry.name or entry
    if type(name) == "string" and name ~= "" then
      local dir = BACKLIGHT_ROOT .. "/" .. name
      if noctalia.fileExists(dir .. "/brightness") and noctalia.fileExists(dir .. "/max_brightness") then
        backlightDir = dir
        return dir
      end
    end
  end
  return nil
end

local function readBrightnessPct()
  local dir = findBacklightDir()
  if not dir then
    return nil
  end
  local cur = tonumber(trim(noctalia.readFile(dir .. "/brightness")))
  local maxv = tonumber(trim(noctalia.readFile(dir .. "/max_brightness")))
  if not cur or not maxv or maxv <= 0 then
    return nil
  end
  local pct = math.floor((cur / maxv) * 100 + 0.5)
  return math.max(1, math.min(100, pct))
end

local function glyphForBrightness(pct)
  if not pct then
    return "brightness-half"
  elseif pct <= 33 then
    return "brightness-down"
  elseif pct <= 66 then
    return "brightness-half"
  else
    return "brightness-up"
  end
end

local function activeKelvin(nl)
  if type(nl) ~= "table" then
    return 4000
  end
  if tonumber(nl.temperatureOverride) and nl.temperatureOverride > 0 then
    return math.floor(nl.temperatureOverride + 0.5)
  end
  if tonumber(nl.currentTemperature) and nl.currentTemperature > 0 then
    return math.floor(nl.currentTemperature + 0.5)
  end
  if tonumber(nl.nightTemperature) and nl.nightTemperature > 0 then
    return math.floor(nl.nightTemperature + 0.5)
  end
  return 4000
end

local function isFilterOn(nl)
  return type(nl) == "table" and (nl.active == true or nl.force == true or (nl.enabled == true and tonumber(nl.temperatureOverride) and nl.temperatureOverride > 0))
end

local function render()
  local filterOn = isFilterOn(nlState)
  barWidget.setGlyph(glyphForBrightness(brightnessPct))
  barWidget.setGlyphColor(filterOn and "primary" or "on_surface")

  local filterValue
  if filterOn then
    filterValue = string.format("Açık (%dK)", activeKelvin(nlState))
  else
    filterValue = "Kapalı"
  end

  barWidget.setTooltip({
    { key = "Parlaklık", value = brightnessPct and string.format("%d%%", brightnessPct) or "—" },
    { key = "Mavi Işık Filtresi", value = filterValue },
  })
end

function update()
  brightnessPct = readBrightnessPct()
  if noctalia.nightlight then
    nlState = noctalia.nightlight.state() or nlState
  end
  render()
  noctalia.setUpdateInterval(1500)
end

function onClick()
  noctalia.togglePanel(PANEL_ID)
end

function onRightClick()
  if not noctalia.nightlight then
    return
  end
  local nl = noctalia.nightlight.state()
  if isFilterOn(nl) then
    noctalia.nightlight.setTemperature(nil)
    noctalia.nightlight.setForce(false)
    noctalia.nightlight.setEnabled(false)
  else
    noctalia.nightlight.setEnabled(true)
    noctalia.nightlight.setForce(true)
  end
end

function onScroll(axis, steps)
  if axis ~= "vertical" or not steps or steps == 0 then
    return
  end
  local delta = math.abs(steps) * 5
  local cmd = steps < 0 and "brightness-up" or "brightness-down"
  noctalia.runAsync({ "noctalia", "msg", cmd, tostring(delta) }, function()
    brightnessPct = readBrightnessPct()
    render()
  end)
end

if noctalia.nightlight and noctalia.nightlight.watch then
  noctalia.nightlight.watch(function(s)
    nlState = type(s) == "table" and s or nlState
    render()
  end)
end

brightnessPct = readBrightnessPct()
render()
