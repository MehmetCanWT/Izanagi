local histories = { {}, {}, {} }
local MAX_POINTS = 60

local function fmtGb(mb)
  if not mb then return nil end
  return string.format("%.1f GB", mb / 1024)
end

local function fmtTemp(c)
  if not c then return nil end
  return string.format("%.0f°C", c)
end

local function pushSample(points, pct)
  if pct == nil then
    table.clear(points)
    return
  end
  local clamped = math.clamp(pct / 100, 0, 1)
  if #points == 0 then
    table.insert(points, clamped)
  end
  table.insert(points, clamped)
  if #points > MAX_POINTS then
    table.remove(points, 1)
  end
end

local function metricRow(name, subtext, pct, points, accent)
  local leftItems = {
    ui.label({
      text = name,
      fontFamily = "0xProto Nerd Font",
      fontSize = 15,
      fontWeight = "bold",
      color = "#ffffff",
      shadow = true,
    }),
  }
  if subtext and subtext ~= "" then
    table.insert(leftItems, ui.label({
      text = subtext,
      fontFamily = "0xProto Nerd Font Mono",
      fontSize = 12,
      fontWeight = "medium",
      color = "#ffffffb0",
      shadow = true,
    }))
  end

  return ui.column({ gap = 4, align = "stretch" }, {
    ui.row({ justify = "space_between", align = "center" }, {
      ui.row({ gap = 8, align = "center" }, leftItems),
      ui.label({
        text = pct and string.format("%.0f%%", pct) or "—",
        fontFamily = "0xProto Nerd Font Mono",
        fontSize = 17,
        fontWeight = "bold",
        color = "#ffffff",
        shadow = true,
      }),
    }),
    ui.column({ gap = 0, align = "stretch" }, {
      ui.graph({
        values = points,
        width = 280,
        height = 38,
        color = accent,
        lineWidth = 2.5,
        fillOpacity = 0.26,
      }),
      ui.box({
        width = 280,
        height = 1,
        fill = "#ffffff28",
      }),
    }),
  })
end

function update()
  noctalia.setGpuMonitoring(true)
  local sample = noctalia.systemStats() or {}
  local cpu = sample.cpu or {}
  local ram = sample.ram or {}
  local gpu = sample.gpu or {}

  pushSample(histories[1], cpu.usagePercent)
  pushSample(histories[2], ram.usagePercent)
  pushSample(histories[3], gpu.usagePercent)

  local ramSub = (ram.usedMb and ram.totalMb)
    and string.format("%s / %s", fmtGb(ram.usedMb), fmtGb(ram.totalMb))
    or nil

  local rows = {
    metricRow("CPU", fmtTemp(cpu.tempC), cpu.usagePercent, histories[1], "primary"),
    metricRow("RAM", ramSub, ram.usagePercent, histories[2], "secondary"),
    metricRow("GPU", fmtTemp(gpu.tempC), gpu.usagePercent, histories[3], "tertiary"),
  }

  desktopWidget.render(ui.column({ gap = 12, align = "stretch", width = 280 }, rows))
  noctalia.setUpdateInterval(2000)
end
