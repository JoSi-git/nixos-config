#!/usr/bin/env bash
# Show the active keybinds in rofi, asked from Hyprland over IPC so it is the
# real effective set.

set -euo pipefail

hyprctl binds -j | jq -r '
  # modmask bits as Hyprland reports them
  def mods:
    [ { b: 1,  n: "SHIFT" },
      { b: 2,  n: "CAPS"  },
      { b: 4,  n: "CTRL"  },
      { b: 8,  n: "ALT"   },
      { b: 64, n: "SUPER" }
    ] as $m
    | . as $mask
    | [ $m[] | select(($mask / .b | floor) % 2 == 1) | .n ];

  def flags:
    [ if .locked      then "lock"    else empty end,
      if .release     then "release" else empty end,
      if .repeat      then "repeat"  else empty end,
      if .mouse       then "mouse"   else empty end,
      if .longPress   then "hold"    else empty end
    ] | if length > 0 then " (" + join(",") + ")" else "" end;

  map(
    ((.modmask | mods) + [.key] | join(" + ")) as $keys
    | (if .has_description and .description != "" then .description
       elif .arg != "" then .dispatcher + " " + .arg
       else .dispatcher end) as $action
    | "\($keys)\(flags)  =  \($action)"
  )
  | sort
  | .[]
' | rofi -dmenu -i -p binds -theme-str 'window {width: 50%;} listview {columns: 1;}'
