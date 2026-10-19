#!/usr/bin/env bash
# hyprctl keyword does not work with the lua config, so this goes through eval.

set -euo pipefail

[[ $(hyprctl getoption decoration:blur:enabled -j | jq -r '.bool') == true ]] \
  && want=false || want=true

hyprctl eval "hl.config({ decoration = { blur = { enabled = $want } } })" > /dev/null
