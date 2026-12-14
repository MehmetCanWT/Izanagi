--!nonstrict
-- Izanagi Brightness + Blue Light Filter attached popup panel.
--
-- Controls:
--   1. Screen brightness slider (1% - 100%)
--   2. Blue Light Filter (Night Light) on/off toggle
--   3. Color temperature slider (2000K - 6500K, 50K steps) + quick presets

local BACKLIGHT_ROOT = "/sys/class/backlight"
local MIN_KELVIN = 2000
local MAX_KELVIN = 6500
local STEP_KELVIN = 50
local PRESETS = {
  { label = "2700K", kelvin = 2700 },
  { label = "3500K", kelvin = 3500 },
  { label = "4500K", kelvin = 4500 },
  { label = "5500K", kelvin = 5500 },
}

local backlightDir = nil
local brightnessPct = 50
local pendingBrightness = nil
local brightnessInFlight = false

local nlState = noctalia.nightlight and noctalia.nightlight.state() or {
  enabled = false,
  force = false,
  active = false,
  currentTemperature = -1,
  targetTemperature = -1,
  dayTemperature = 6500,
  nightTemperature = 4000,
  temperatureOverride = -1,
}
local draftKelvin = nil
local lastAppliedKelvin = nil

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function snapKelvin(v)
  local n = tonumber(v) or 4000
  local snapped = math.floor(n / STEP_KELVIN + 0.5) * STEP_KELVIN
  return clamp(snapped, MIN_KELVIN, MAX_KELVIN)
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
    return brightnessPct
  end
  local cur = tonumber(trim(noctalia.readFile(dir .. "/brightness")))
  local maxv = tonumber(trim(noctalia.readFile(dir .. "/max_brightness")))
  if not cur or not maxv or maxv <= 0 then
    return brightnessPct
  end
  return clamp(math.floor((cur / maxv) * 100 + 0.5), 1, 100)
end

local function isFilterOn(nl)
  return type(nl) == "table" and (nl.active == true or nl.force == true or (nl.enabled == true and tonumber(nl.temperatureOverride) and nl.temperatureOverride > 0))
end

local function currentKelvin()
  if draftKelvin then
    return draftKelvin
  end
  if type(nlState) == "table" then
    if tonumber(nlState.temperatureOverride) and nlState.temperatureOverride > 0 then
      return snapKelvin(nlState.temperatureOverride)
    end
    if isFilterOn(nlState) and tonumber(nlState.targetTemperature) and nlState.targetTemperature > 0 then
      return snapKelvin(nlState.targetTemperature)
    end
    if tonumber(nlState.nightTemperature) and nlState.nightTemperature > 0 then
      return snapKelvin(nlState.nightTemperature)
    end
  end
  return 4000
end

local function flushBrightness()
  if brightnessInFlight or pendingBrightness == nil then
    return
  end
  local target = pendingBrightness
  pendingBrightness = nil
  brightnessInFlight = true
  noctalia.runAsync({ "brightnessctl", "-q", "set", string.format("%d%%", target) }, function()
    brightnessInFlight = false
    if pendingBrightness ~= nil then
      flushBrightness()
    end
  end)
end

local function applyBrightness(pct)
  local clamped = clamp(math.floor((tonumber(pct) or brightnessPct) + 0.5), 1, 100)
  brightnessPct = clamped
  pendingBrightness = clamped
  flushBrightness()
end

local function persistNightTemperature(kelvin)
  noctalia.runAsync({ "noctalia", "msg", "config-set", "nightlight.temperature_night", tostring(kelvin) })
end

local function setFilterEnabled(enable, kelvinOverride)
  if not noctalia.nightlight then
    return
  end
  if enable then
    local targetK = snapKelvin(kelvinOverride or currentKelvin())
    draftKelvin = targetK
    lastAppliedKelvin = targetK
    noctalia.nightlight.setEnabled(true)
    noctalia.nightlight.setForce(true)
    noctalia.nightlight.setTemperature(targetK)
  else
    draftKelvin = nil
    lastAppliedKelvin = nil
    noctalia.nightlight.setTemperature(nil)
    noctalia.nightlight.setForce(false)
    noctalia.nightlight.setEnabled(false)
  end
end

local function applyKelvinLive(kelvin)
  if not noctalia.nightlight then
    return
  end
  local targetK = snapKelvin(kelvin)
  draftKelvin = targetK
  if lastAppliedKelvin == targetK and isFilterOn(nlState) then
    return
  end
  lastAppliedKelvin = targetK
  if not isFilterOn(nlState) then
    noctalia.nightlight.setEnabled(true)
    noctalia.nightlight.setForce(true)
  end
  noctalia.nightlight.setTemperature(targetK)
end

local function render()
  local filterOn = isFilterOn(nlState)
  local kelvin = currentKelvin()

  local presetButtons = {}
  for _, preset in ipairs(PRESETS) do
    local isSelected = filterOn and math.abs(kelvin - preset.kelvin) <= STEP_KELVIN
    local targetK = preset.kelvin
    presetButtons[#presetButtons + 1] = ui.button({
      text = preset.label,
      controlSize = "sm",
      variant = isSelected and "primary" or "ghost",
      selected = isSelected,
      flexGrow = 1,
      onClick = function()
        setFilterEnabled(true, targetK)
        persistNightTemperature(targetK)
        render()
      end,
    })
  end

  local statusText = filterOn
    and string.format("%dK", kelvin)
    or string.format("Kapalı · %dK", kelvin)

  panel.render(ui.column({ padding = 16, gap = 12, align = "stretch" }, {
    -- Brightness section
    ui.column({ gap = 8, align = "stretch" }, {
      ui.row({ align = "center", gap = 8 }, {
        ui.glyph({ name = "brightness-up", size = 18, color = "primary" }),
        ui.label({ text = "Parlaklık", fontSize = 14, fontWeight = "bold" }),
        ui.spacer({ flexGrow = 1 }),
        ui.label({
          text = string.format("%d%%", brightnessPct),
          fontSize = 13,
          fontWeight = "medium",
          color = "on_surface_variant",
        }),
      }),
      ui.slider({
        key = "brightness_slider",
        min = 1,
        max = 100,
        step = 1,
        value = brightnessPct,
        onChange = function(val)
          applyBrightness(val)
          render()
        end,
        onDragEnd = function()
          brightnessPct = readBrightnessPct()
          render()
        end,
      }),
    }),

    ui.separator({}),

    -- Blue Light Filter (Night Light) section
    ui.column({ gap = 10, align = "stretch" }, {
      ui.row({ align = "center", gap = 8 }, {
        ui.glyph({
          name = "moon-stars",
          size = 18,
          color = filterOn and "primary" or "on_surface_variant",
        }),
        ui.column({ gap = 1, flexGrow = 1 }, {
          ui.label({ text = "Mavi Işık Filtresi", fontSize = 14, fontWeight = "bold" }),
          ui.label({
            text = statusText,
            fontSize = 11,
            color = filterOn and "primary" or "on_surface_variant",
          }),
        }),
        ui.toggle({
          key = "bluelight_toggle",
          checked = filterOn,
          onChange = function(val)
            local nextOn = (val == true or val == "true")
            setFilterEnabled(nextOn, kelvin)
            render()
          end,
        }),
      }),

      ui.column({ gap = 4, align = "stretch" }, {
        ui.slider({
          key = "kelvin_slider",
          min = MIN_KELVIN,
          max = MAX_KELVIN,
          step = STEP_KELVIN,
          value = kelvin,
          onChange = function(val)
            applyKelvinLive(val)
            render()
          end,
          onDragEnd = function()
            local k = currentKelvin()
            persistNightTemperature(k)
            draftKelvin = nil
            render()
          end,
        }),
        ui.row({ align = "center" }, {
          ui.label({ text = "Sıcak (2000K)", fontSize = 10, color = "on_surface_variant" }),
          ui.spacer({ flexGrow = 1 }),
          ui.label({ text = "Doğal (6500K)", fontSize = 10, color = "on_surface_variant" }),
        }),
      }),

      ui.row({ gap = 6, align = "center" }, presetButtons),
    }),
  }))
end

function onOpen()
  brightnessPct = readBrightnessPct()
  draftKelvin = nil
  lastAppliedKelvin = nil
  if noctalia.nightlight then
    nlState = noctalia.nightlight.state() or nlState
  end
  render()
end

function onClose()
  draftKelvin = nil
end

if noctalia.nightlight and noctalia.nightlight.watch then
  noctalia.nightlight.watch(function(s)
    nlState = type(s) == "table" and s or nlState
    render()
  end)
end

brightnessPct = readBrightnessPct()
render()
