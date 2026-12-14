local runtimeDir = noctalia.getenv("XDG_RUNTIME_DIR") .. "/sonata"
local nowPlayingPath = runtimeDir .. "/now_playing.json"
local coverSize = 280

local socketPath, failedMotion, previousMotion
local switchFrame = false

local lastRawNowPlaying = nil
local currentSong = nil
local anchorPosMs = 0
local anchorClockMs = 0
local lastObservedPosMs = nil
local lastTrackId = nil
local lastStatus = nil

local remoteArtUrl = nil
local remoteArtPath = nil
local remoteArtFetching = false

local frameAccumMs = 0

local function quote(s)
  return "'" .. string.gsub(s, "'", "'\\''") .. "'"
end

noctalia.runStream("exec python3 -B " .. quote(noctalia.pluginDir() .. "/motion.py"), function(line)
  local ok, msg = pcall(function() return noctalia.json.decode(line) end)
  if ok and msg then
    if msg.socket then socketPath = msg.socket end
    if msg.failed then failedMotion = msg.failed end
  end
end)

local function localArt(path, url)
  if path and path ~= "" and noctalia.fileInfo(path) then return path end
  if url and string.sub(url, 1, 7) == "file://" then
    local file = noctalia.string.urlDecode(string.sub(url, 8))
    if noctalia.fileInfo(file) then return file end
  end
  return nil
end

local function ensureRemoteArt(url)
  if not url or url == "" or string.sub(url, 1, 4) ~= "http" then return nil end
  if remoteArtUrl == url and remoteArtPath and noctalia.fileInfo(remoteArtPath) then
    return remoteArtPath
  end
  if remoteArtFetching and remoteArtUrl == url then
    return nil
  end
  remoteArtUrl = url
  remoteArtPath = nil
  remoteArtFetching = true
  local dataDir = noctalia.pluginDataDir()
  if not dataDir then
    remoteArtFetching = false
    return nil
  end
  local dest = dataDir .. "/cover.img"
  noctalia.download(url, dest, function(ok)
    remoteArtFetching = false
    if ok and remoteArtUrl == url then
      remoteArtPath = dest
    end
  end)
  return nil
end

local function fmtMs(ms)
  if not ms or ms < 0 then return "0:00" end
  local total = math.floor(ms / 1000)
  local mins = math.floor(total / 60)
  local secs = total % 60
  return string.format("%d:%02d", mins, secs)
end

local function getLivePosMs()
  if not currentSong then return 0 end
  local pos = anchorPosMs
  if currentSong.is_playing then
    pos = anchorPosMs + math.max(0, noctalia.nowMs() - anchorClockMs)
  end
  local pb = currentSong.playback
  local dur = pb and pb.duration_ms
  if dur and dur > 0 then
    pos = math.clamp(pos, 0, dur)
  end
  return pos
end

local function control(glyph, command)
  return ui.button({
    glyph = glyph,
    glyphSize = 18,
    variant = "ghost",
    controlSize = "sm",
    width = 38,
    height = 34,
    onClick = function()
      noctalia.runAsync({ "playerctl", "-p", "sonata", command }, function() end)
    end,
  })
end

local function coverPlaceholder()
  return ui.column({
    width = coverSize,
    height = coverSize,
    radius = 14,
    fill = "#ffffff12",
    border = "#ffffff24",
    borderWidth = 1,
    align = "center",
    justify = "center",
  }, {
    ui.glyph({
      name = "music",
      size = 52,
      color = "#ffffff55",
    }),
  })
end

local function renderWidget()
  desktopWidget.setVisible(true)
  local song = currentSong
  local active = song and song.title and song.title ~= "" and
    (song.status == "Playing" or song.status == "Paused")

  if not active then
    desktopWidget.setNeedsFrameTick(false)
    desktopWidget.render(ui.column({ gap = 10, align = "start", width = coverSize }, {
      coverPlaceholder(),
      ui.column({ gap = 2, align = "start", width = coverSize }, {
        ui.label({
          text = "Not Playing",
          fontFamily = "0xProto Nerd Font",
          fontSize = 18,
          fontWeight = "bold",
          color = "#ffffffcc",
          shadow = true,
          maxWidth = coverSize,
          maxLines = 1,
        }),
        ui.label({
          text = "Sonata",
          fontFamily = "0xProto Nerd Font",
          fontSize = 14,
          fontWeight = "medium",
          color = "#ffffff70",
          shadow = true,
          maxWidth = coverSize,
          maxLines = 1,
        }),
      }),
      ui.progress({
        progress = 0,
        width = coverSize,
        height = 4,
        radius = 2,
        fill = "primary",
        track = "#ffffff28",
      }),
      ui.row({ justify = "space_between", align = "center", width = coverSize }, {
        ui.row({ gap = 4, align = "center" }, {
          control("player-skip-back", "previous"),
          control("player-play", "play-pause"),
          control("player-skip-forward", "next"),
        }),
        ui.label({
          text = "0:00 / 0:00",
          fontFamily = "0xProto Nerd Font Mono",
          fontSize = 12,
          fontWeight = "medium",
          color = "#ffffff70",
          shadow = true,
        }),
      }),
    }))
    return
  end

  desktopWidget.setNeedsFrameTick(song.is_playing == true)

  local art = song.artwork or {}
  local motion = localArt(art.motion_path or song.motion_art_path, art.motion_url or song.motion_art_url)
  local still = localArt(art.static_path or song.art_path, art.static_url or song.art_url)
    or ensureRemoteArt(art.static_url or song.art_url)

  local accent = (art.ambient_hex and art.ambient_hex ~= "") and art.ambient_hex or "primary"

  local items = {}
  if song.is_playing and socketPath and motion and motion ~= failedMotion and not switchFrame then
    table.insert(items, ui.pixelStream({
      key = "motion-" .. motion,
      path = socketPath,
      width = coverSize,
      height = coverSize,
      fit = "cover",
      radius = 14,
    }))
  elseif still then
    table.insert(items, ui.image({
      path = still,
      width = coverSize,
      height = coverSize,
      fit = "cover",
      radius = 14,
    }))
  else
    table.insert(items, coverPlaceholder())
  end
  switchFrame = false

  local livePosMs = getLivePosMs()
  local pb = song.playback or {}
  local durMs = pb.duration_ms or ((song.duration_secs or 0) * 1000)
  local progressRatio = (durMs and durMs > 0) and math.clamp(livePosMs / durMs, 0, 1) or (song.progress_ratio or 0)

  table.insert(items, ui.column({ gap = 2, align = "start", width = coverSize }, {
    ui.label({
      text = song.title,
      fontFamily = "0xProto Nerd Font",
      fontSize = 18,
      fontWeight = "bold",
      color = "#ffffff",
      shadow = true,
      maxWidth = coverSize,
      maxLines = 1,
    }),
    ui.label({
      text = song.artist or "",
      fontFamily = "0xProto Nerd Font",
      fontSize = 14,
      fontWeight = "medium",
      color = "#ffffffcc",
      shadow = true,
      maxWidth = coverSize,
      maxLines = 1,
    }),
  }))

  table.insert(items, ui.progress({
    progress = progressRatio,
    width = coverSize,
    height = 4,
    radius = 2,
    fill = accent,
    track = "#ffffff33",
  }))

  table.insert(items, ui.row({ justify = "space_between", align = "center", width = coverSize }, {
    ui.row({ gap = 4, align = "center" }, {
      control("player-skip-back", "previous"),
      control(song.is_playing and "player-pause" or "player-play", "play-pause"),
      control("player-skip-forward", "next"),
    }),
    ui.label({
      text = string.format("%s / %s", fmtMs(livePosMs), fmtMs(durMs)),
      fontFamily = "0xProto Nerd Font Mono",
      fontSize = 12,
      fontWeight = "medium",
      color = "#ffffffaa",
      shadow = true,
    }),
  }))

  desktopWidget.render(ui.column({ gap = 10, align = "start", width = coverSize }, items))
end

local hasRendered = false

function update()
  noctalia.setUpdateInterval(200)
  local raw = noctalia.readFile(nowPlayingPath)
  if not raw or raw == "" then
    if currentSong ~= nil or not hasRendered then
      currentSong = nil
      lastRawNowPlaying = nil
      hasRendered = true
      renderWidget()
    end
    return
  end

  if raw == lastRawNowPlaying and hasRendered then
    return
  end
  lastRawNowPlaying = raw
  hasRendered = true

  local ok, song = pcall(function() return noctalia.json.decode(raw) end)
  if not ok or not song then
    return
  end

  local art = song.artwork or {}
  local motion = localArt(art.motion_path or song.motion_art_path, art.motion_url or song.motion_art_url)
  if previousMotion ~= motion then
    switchFrame = true
    previousMotion = motion
  end

  local pb = song.playback or {}
  local posMs = pb.position_ms or ((song.position_secs or 0) * 1000)
  local trackId = song.track_id or song.title or ""
  local status = song.status or ""

  if posMs ~= lastObservedPosMs or trackId ~= lastTrackId or status ~= lastStatus then
    anchorPosMs = posMs
    anchorClockMs = noctalia.nowMs()
    lastObservedPosMs = posMs
    lastTrackId = trackId
    lastStatus = status
  end

  currentSong = song
  renderWidget()
end

function onFrameTick(deltaMs)
  if not currentSong or not currentSong.is_playing then return end
  frameAccumMs = frameAccumMs + (tonumber(deltaMs) or 16)
  if frameAccumMs < 250 then return end
  frameAccumMs = 0
  renderWidget()
end
