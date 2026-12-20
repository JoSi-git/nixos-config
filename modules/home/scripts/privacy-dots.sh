#!/usr/bin/env bash
# dependencies: pipewire (pw-dump), jq, psmisc (fuser), glib (gdbus), procps (pgrep)
set -euo pipefail

JQ_BIN="${JQ:-jq}"
PW_DUMP_CMD="${PW_DUMP:-pw-dump}"

mic=0
cam=0
loc=0
scr=0

mic_app=""
cam_app=""
loc_app=""
scr_app=""

# mic & screen sharing: one pw-dump, one jq pass
# shellcheck disable=SC2016
if command -v "$PW_DUMP_CMD" >/dev/null 2>&1 && command -v "$JQ_BIN" >/dev/null 2>&1; then
  pw_tsv="$($PW_DUMP_CMD 2>/dev/null | $JQ_BIN -r '
    def running: select((.info.state=="running") or (.state=="running"));
    ( [ .[]
        | select(.type=="PipeWire:Interface:Node")
        | select((.info.props."media.class"=="Audio/Source") or (.info.props."media.class"=="Audio/Source/Virtual"))
        | running ] | length > 0 ) as $mic
    | ( [ .[]
        | select(.type=="PipeWire:Interface:Node")
        | select(.info.props."media.class"=="Stream/Input/Audio")
        | running
        | .info.props["node.name"] ] | unique | join(", ") ) as $mic_app
    | ( [ .[]
        | select(.info?.props?)
        | select((.info.props["media.name"]? // "") | test("^(xdph-streaming|gsr-default|game capture)")) ] | length > 0 ) as $scr
    | ( [ .[]
        | select(.type=="PipeWire:Interface:Node")
        | select((.info.props."media.class"=="Stream/Input/Video") or (.info.props."media.name"=="gsr-default_output") or (.info.props."media.name"=="game capture"))
        | running
        | .info.props["media.name"] ] | unique | join(", ") ) as $scr_app
    | [ (if $mic then 1 else 0 end), $mic_app, (if $scr then 1 else 0 end), $scr_app ] | @tsv
  ' 2>/dev/null)" || pw_tsv=""
  IFS=$'\t' read -r mic mic_app scr scr_app <<<"$pw_tsv" || true
  mic="${mic:-0}"; scr="${scr:-0}"
fi

# camera
if command -v fuser >/dev/null 2>&1; then
  for dev in /dev/video*; do
    [ -e "$dev" ] || continue
    pids=$(fuser "$dev" 2>/dev/null) || continue
    [ -n "$pids" ] || continue
    cam=1
    for pid in $pids; do
      pname=$(ps -p "$pid" -o comm=) || true
      [[ -n "$pname" ]] && cam_app+="$pname, "
    done
  done
  cam_app="${cam_app%, }"
fi

# location
if command -v gdbus >/dev/null 2>&1; then
    if pids=$(pgrep -x geoclue); then
        loc=1
        for pid in $pids; do
            pname=$(ps -p "$pid" -o comm=)
            [[ -n "$pname" ]] && loc_app+="$pname, "
        done
        loc_app="${loc_app%, }"
    else
        loc=0
    fi
fi

# output
green="#30D158"
orange="#FF9F0A"
blue="#0A84FF"
purple="#9B32FA"

dot() {
  local on="$1" color="$2"
  if [[ "$on" -eq 1 ]]; then
    printf '<span foreground="%s">●</span>' "$color"
  else
    printf ''
  fi
}

dots=()
mic_dot="$(dot "$mic" "$green")"; [[ -n "$mic_dot" ]] && dots+=("$mic_dot")
cam_dot="$(dot "$cam" "$orange")"; [[ -n "$cam_dot" ]] && dots+=("$cam_dot")
loc_dot="$(dot "$loc" "$blue")"; [[ -n "$loc_dot" ]] && dots+=("$loc_dot")
scr_dot="$(dot "$scr" "$purple")"; [[ -n "$scr_dot" ]] && dots+=("$scr_dot")

text="${dots[*]}"

if [[ -n "$mic_app" ]]; then
  mic_status="Mic: $mic_app"
else
  mic_status="Mic: off"
fi

if [[ -n "$cam_app" ]]; then
  cam_status="Cam: $cam_app"
else
  cam_status="Cam: off"
fi

if [[ -n "$loc_app" ]]; then
  loc_status="Location: $loc_app"
else
  loc_status="Location: off"
fi

if [[ -n "$scr_app" ]]; then
  scr_status="Screen sharing: $scr_app"
else
  scr_status="Screen sharing: off"
fi

tooltip="$mic_status  |  $cam_status  |  $loc_status  |  $scr_status"

classes="privacydot"
[[ $mic -eq 1 ]] && classes="$classes mic-on" || classes="$classes mic-off"
[[ $cam -eq 1 ]] && classes="$classes cam-on" || classes="$classes cam-off"
[[ $loc -eq 1 ]] && classes="$classes loc-on" || classes="$classes loc-off"
[[ $scr -eq 1 ]] && classes="$classes scr-on" || classes="$classes scr-off"

jq -c -n --arg text "$text" --arg tooltip "$tooltip" --arg class "$classes" \
  '{text:$text, tooltip:$tooltip, class:$class}'
