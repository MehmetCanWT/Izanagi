#!/usr/bin/env bash
set -euo pipefail

for target in launcher wallpaper clipboard keybinds switcher cast power wifi bluetooth audio brightness calendar battery notifications; do
    if [ "$(qs ipc call "$target" closeIfOpen 2>/dev/null || true)" = "true" ]; then
        exit 0
    fi
done

addr="$(
    jq -nr \
        --argjson pos "$(hyprctl cursorpos -j)" \
        --argjson mons "$(hyprctl monitors -j)" \
        --argjson cls "$(hyprctl clients -j)" '
        ([$mons[] | (.activeWorkspace.id, (select(.specialWorkspace.id != 0) | .specialWorkspace.id))] | unique) as $vis |
        [
            $cls[] | select(
                .mapped == true and .hidden == false and
                ((.pinned == true) or (.workspace.id as $w | $vis | index($w) != null)) and
                ($pos.x >= .at[0] and $pos.x < (.at[0] + .size[0]) and $pos.y >= .at[1] and $pos.y < (.at[1] + .size[1]))
            )
        ] | sort_by(
            -(if (.fullscreen // 0) > 0 then 3 elif .pinned then 2 elif .floating then 1 else 0 end),
            .focusHistoryID
        ) | .[0].address // empty
    ' 2>/dev/null || true
)"

if [ -n "$addr" ]; then
    hyprctl --batch "dispatch hl.dsp.focus({ window = 'address:$addr' }); dispatch hl.dsp.window.close()" >/dev/null
else
    hyprctl dispatch "hl.dsp.window.close()" >/dev/null
fi
