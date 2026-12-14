local detector = noctalia.pluginDir() .. "/game_detect.py"
local gamerModeDataDir = noctalia.getenv("HOME") .. "/.local/state/noctalia/plugins/data/nomadcxx/gamer-mode"

local autoEnabled = false
local activeGame = nil
local missedChecks = 0
local inFlight = false
local GRACE_CHECKS = 2 -- 2 * 3s = 6s grace before disabling

local function isGamerModeActive()
  local files = noctalia.listDir(gamerModeDataDir)
  if not files then return false end
  for i = 1, #files do
    if string.find(files[i], "session", 1, true) or string.find(files[i], "snapshot", 1, true) then
      return true
    end
  end
  return false
end

local function setGamerMode(enable)
  local action = enable and "enable" or "disable"
  noctalia.runAsync({ "noctalia", "msg", "plugin", "nomadcxx/gamer-mode:service", "all", action }, function() end)
end

function update()
  noctalia.setUpdateInterval(3000)
  if inFlight then return end
  inFlight = true

  noctalia.runAsync({ "python3", "-B", detector }, function(ok, stdout)
    inFlight = false
    local detected = ok and noctalia.string.trim(stdout or "") or ""
    if detected ~= "" then
      missedChecks = 0
      if not activeGame then
        activeGame = detected
        if not isGamerModeActive() then
          autoEnabled = true
          setGamerMode(true)
        else
          autoEnabled = false
        end
      end
    else
      if activeGame then
        missedChecks = missedChecks + 1
        if missedChecks >= GRACE_CHECKS then
          activeGame = nil
          missedChecks = 0
          if autoEnabled then
            autoEnabled = false
            setGamerMode(false)
          end
        end
      end
    end
  end)
end
