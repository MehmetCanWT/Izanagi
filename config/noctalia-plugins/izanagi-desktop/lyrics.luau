local runtimeDir = noctalia.getenv("XDG_RUNTIME_DIR") .. "/sonata"
local nowPlayingPath = runtimeDir .. "/now_playing.json"
local lyricsPath = runtimeDir .. "/lyrics.json"
local widgetWidth = 280

local lastRawNowPlaying = nil
local currentSong = nil
local anchorPosMs = 0
local anchorClockMs = 0
local lastObservedPosMs = nil
local lastTrackId = nil
local lastStatus = nil
local lyricOffsetMs = 0

local lyricsTrackId = nil
local lyricsMtime = nil
local lyricsSize = nil
local lyricsData = nil

local cachedWordIdx = nil
local cachedWordRanges = nil
local cachedWordTimings = nil

local frameAccumMs = 0

local function reloadLyricsIfNeeded(trackId)
  local info = noctalia.fileInfo(lyricsPath)
  if not info then
    lyricsData = nil
    lyricsTrackId = nil
    lyricsMtime = nil
    lyricsSize = nil
    cachedWordIdx = nil
    return
  end
  if lyricsTrackId == trackId and lyricsMtime == info.mtime and lyricsSize == info.size and lyricsData then
    return
  end
  local raw = noctalia.readFile(lyricsPath)
  if not raw or raw == "" then return end
  local ok, parsed = pcall(function() return noctalia.json.decode(raw) end)
  if ok and parsed then
    lyricsData = parsed
    lyricsTrackId = trackId
    lyricsMtime = info.mtime
    lyricsSize = info.size
    cachedWordIdx = nil
    cachedWordRanges = nil
    cachedWordTimings = nil
  end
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

local function findActiveLine(lines, posMs)
  if not lines or #lines == 0 then return nil end
  local active = nil
  for i = 1, #lines do
    local line = lines[i]
    if line.start_ms and line.start_ms <= posMs then
      active = i
    else
      break
    end
  end
  return active
end

local function buildWordCache(idx, line)
  if cachedWordIdx == idx then
    return cachedWordRanges, cachedWordTimings
  end
  cachedWordIdx = idx
  cachedWordRanges = nil
  cachedWordTimings = nil

  local words = line and line.words
  if not words or #words == 0 or not line.text or line.text == "" then
    return nil, nil
  end

  local ranges = {}
  local timings = {}
  local cursor = 1
  local lineEnd = line.end_ms or (line.start_ms + 3000)

  for i = 1, #words do
    local w = words[i]
    if w.text and w.text ~= "" then
      local s, e = string.find(line.text, w.text, cursor, true)
      if s and e then
        local wStart = w.start_ms or line.start_ms or 0
        local wEnd = w.end_ms
        if not wEnd or wEnd <= wStart then
          local nextW = words[i + 1]
          if nextW and nextW.start_ms and nextW.start_ms > wStart then
            wEnd = nextW.start_ms
          else
            wEnd = math.max(lineEnd, wStart + 300)
          end
        end
        table.insert(ranges, s)
        table.insert(ranges, e)
        table.insert(timings, { start_ms = wStart, end_ms = wEnd })
        cursor = e + 1
      end
    end
  end

  if #timings > 0 then
    cachedWordRanges = ranges
    cachedWordTimings = timings
  end
  return cachedWordRanges, cachedWordTimings
end

local function computeWordProgress(timings, posMs)
  local n = #timings
  for i = 1, n do
    local t = timings[i]
    if posMs < t.end_ms then
      if posMs <= t.start_ms then
        return i - 1
      end
      local span = math.max(1, t.end_ms - t.start_ms)
      return (i - 1) + math.clamp((posMs - t.start_ms) / span, 0, 1)
    end
  end
  return n
end

local function renderLyrics()
  local song = currentSong
  if not song or not song.title or song.title == "" or
      (song.status ~= "Playing" and song.status ~= "Paused") then
    desktopWidget.setNeedsFrameTick(false)
    desktopWidget.setVisible(false)
    desktopWidget.render(ui.column({}, {}))
    return
  end

  local lyricPosMs = getLivePosMs() + lyricOffsetMs + 35
  local prevText, activeText, nextText = nil, nil, nil
  local fillRanges, fillProgress = nil, nil

  if lyricsData and lyricsData.is_synced and lyricsData.lines and #lyricsData.lines > 0 then
    local lines = lyricsData.lines
    local idx = findActiveLine(lines, lyricPosMs)
    if idx then
      local cur = lines[idx]
      activeText = cur.text
      local ranges, timings = buildWordCache(idx, cur)
      if ranges and timings then
        fillRanges = ranges
        fillProgress = computeWordProgress(timings, lyricPosMs)
      else
        local sMs = cur.start_ms or 0
        local eMs = cur.end_ms or (sMs + 3000)
        fillProgress = math.clamp((lyricPosMs - sMs) / math.max(1, eMs - sMs), 0, 1)
      end
      if idx > 1 and lines[idx - 1] and lines[idx - 1].text and lines[idx - 1].text ~= "" then
        prevText = lines[idx - 1].text
      end
      if lines[idx + 1] and lines[idx + 1].text and lines[idx + 1].text ~= "" then
        nextText = lines[idx + 1].text
      end
    elseif lines[1] and lines[1].text and lines[1].text ~= "" then
      nextText = lines[1].text
    end
  else
    local fallback = (song.lyrics and song.lyrics.current and song.lyrics.current.text) or song.lyric
    if fallback and fallback ~= "" then
      activeText = fallback
      fillProgress = 1
    end
    local fallbackPrev = song.lyrics and song.lyrics.previous and song.lyrics.previous.text
    if fallbackPrev and fallbackPrev ~= "" then
      prevText = fallbackPrev
    end
    local fallbackNext = song.lyrics and song.lyrics.next and song.lyrics.next.text
    if fallbackNext and fallbackNext ~= "" then
      nextText = fallbackNext
    end
  end

  if not activeText and not nextText then
    desktopWidget.setNeedsFrameTick(false)
    desktopWidget.setVisible(false)
    desktopWidget.render(ui.column({}, {}))
    return
  end

  desktopWidget.setVisible(true)
  desktopWidget.setNeedsFrameTick(song.is_playing == true)

  local rows = {}
  if prevText and prevText ~= "" then
    table.insert(rows, ui.label({
      text = prevText,
      fontFamily = "0xProto Nerd Font",
      fontSize = 12,
      fontWeight = "normal",
      color = "#ffffff48",
      textAlign = "center",
      shadow = true,
      maxWidth = widgetWidth,
      maxLines = 1,
    }))
  end

  if activeText and activeText ~= "" then
    local fillProps = {
      text = activeText,
      fontFamily = "0xProto Nerd Font",
      fontSize = 17,
      fontWeight = "bold",
      color = "#ffffff48",
      fillColor = "#ffffff",
      fillProgress = fillProgress or 1,
      textAlign = "center",
      shadow = true,
      maxWidth = widgetWidth,
    }
    if fillRanges then
      fillProps.fillRanges = fillRanges
    end
    table.insert(rows, ui.fillLabel(fillProps))
  end

  if nextText and nextText ~= "" then
    table.insert(rows, ui.label({
      text = nextText,
      fontFamily = "0xProto Nerd Font",
      fontSize = 13,
      fontWeight = "medium",
      color = "#ffffff70",
      textAlign = "center",
      shadow = true,
      maxWidth = widgetWidth,
      maxLines = 1,
    }))
  end

  desktopWidget.render(ui.column({
    gap = 5,
    align = "center",
    justify = "end",
    width = widgetWidth,
    height = 76,
  }, rows))
end

function update()
  noctalia.setUpdateInterval(60)
  local raw = noctalia.readFile(nowPlayingPath)
  if not raw or raw == "" then
    if currentSong ~= nil then
      currentSong = nil
      lastRawNowPlaying = nil
      renderLyrics()
    end
    return
  end

  if raw == lastRawNowPlaying then
    return
  end
  lastRawNowPlaying = raw

  local ok, song = pcall(function() return noctalia.json.decode(raw) end)
  if not ok or not song then
    return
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

  local curLyric = song.lyrics and song.lyrics.current
  if curLyric and curLyric.start_ms and curLyric.end_ms and curLyric.progress
      and curLyric.progress > 0.02 and curLyric.progress < 0.98
      and curLyric.end_ms > curLyric.start_ms then
    local inferredLyricPos = curLyric.start_ms + curLyric.progress * (curLyric.end_ms - curLyric.start_ms)
    local delta = inferredLyricPos - posMs
    if math.abs(delta) >= 50 then
      lyricOffsetMs = math.floor(delta / 50 + 0.5) * 50
    else
      lyricOffsetMs = 0
    end
  end

  currentSong = song
  reloadLyricsIfNeeded(trackId)
  renderLyrics()
end

function onFrameTick(deltaMs)
  if not currentSong or not currentSong.is_playing then return end
  frameAccumMs = frameAccumMs + (tonumber(deltaMs) or 16)
  if frameAccumMs < 16 then return end
  frameAccumMs = 0
  renderLyrics()
end
