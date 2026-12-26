#!/usr/bin/env bash
set -euo pipefail

ws=$(hyprctl activeworkspace -j | jq -r '.id')
[ -n "$ws" ] && [ "$ws" != "null" ] || exit 0

special_ws="special:desktop_${ws}"
read -r mode batch < <(
    hyprctl clients -j | jq -r --argjson ws "$ws" --arg sp "$special_ws" '
        ([.[] | select(.workspace.name == $sp) | .address]) as $hidden |
        if ($hidden | length) > 0 then
            "restore " + ($hidden | map("dispatch hl.dsp.window.move({ workspace = \($ws), silent = true, window = \"address:\(.)\" })") | join(";"))
        else
            ([.[] | select(.workspace.id == $ws and .mapped == true) | .address]) as $cur |
            if ($cur | length) > 0 then
                "hide " + ($cur | map("dispatch hl.dsp.window.move({ workspace = \"\($sp)\", silent = true, window = \"address:\(.)\" })") | join(";"))
            else
                "none"
            end
        end'
) || mode="none"

[ -z "$mode" ] || [ "$mode" = "none" ] || [ -z "${batch:-}" ] && exit 0
hyprctl --batch "$batch" >/dev/null

if [ "$mode" = "hide" ]; then
    open_sp=$(hyprctl monitors -j | jq -r '(map(select(.focused == true))[0] // .[0]).specialWorkspace.name // ""')
    if [ "$open_sp" = "$special_ws" ]; then
        hyprctl dispatch "hl.dsp.workspace.toggle_special(\"desktop_${ws}\")" >/dev/null
    fi
fi
