#!/usr/bin/env bash
# hyprctl keyword does not work with the lua config, so this goes through eval.

set -euo pipefail

current=$(hyprctl getoption decoration:active_opacity -j | jq -r '.float')

if [[ $current == 1* ]]; then
  want=0.90
else
  want=1.0
fi

hyprctl eval "hl.config({ decoration = { active_opacity = $want, inactive_opacity = $want } })" > /dev/null
