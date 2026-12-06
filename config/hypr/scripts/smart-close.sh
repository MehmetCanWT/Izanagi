#!/usr/bin/env bash
set -euo pipefail

# 1. Close any open Quickshell overlay/popup in a single fast IPC call
if [ "$(qs ipc call shell closeAny 2>/dev/null || true)" = "true" ]; then
    exit 0
fi

# 2. Strictly close the topmost visible window currently under the mouse cursor
hyprctl dispatch 'function()
    local p = hl.get_cursor_pos()
    if not p then return end
    local best, bestRank, bestHist = nil, -1, 1e9
    for _, w in ipairs(hl.get_windows()) do
        if w.mapped and not w.hidden and (w.pinned or (w.workspace and w.workspace.visible)) then
            local ax = w.at.x or w.at[1]
            local ay = w.at.y or w.at[2]
            local sw = w.size.x or w.size[1]
            local sh = w.size.y or w.size[2]
            if p.x >= ax and p.x < ax + sw and p.y >= ay and p.y < ay + sh then
                local rank = 0
                if (w.fullscreen or 0) > 0 then
                    rank = 4
                elseif w.workspace and w.workspace.special then
                    rank = 3
                elseif w.pinned then
                    rank = 2
                elseif w.floating then
                    rank = 1
                end
                local hist = w.focus_history_id or 9999
                if rank > bestRank or (rank == bestRank and hist < bestHist) then
                    best, bestRank, bestHist = w, rank, hist
                end
            end
        end
    end
    if best then
        hl.dispatch(hl.dsp.focus({ window = best }))
        hl.dispatch(hl.dsp.window.close())
    end
end' >/dev/null
