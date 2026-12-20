#!/usr/bin/env bash
warned_low=false
warned_critical=false
while true; do
    BAT_PATH=$(upower -e | grep 'BAT')

    battery=$(upower -i "$BAT_PATH" | grep "percentage" | awk '{print $2}' | tr -d '%')

    status=$(upower -i "$BAT_PATH" | grep "state" | awk '{print $2}')
    if [ "$status" = "discharging" ]; then
        if [ "$battery" -le 5 ] && [ "$warned_critical" = false ]; then
            notify-send -u critical -i battery-caution \
                "Battery Critical" "Battery is at ${battery}%.\nConnect charger immediately."
            warned_critical=true
            warned_low=true
        elif [ "$battery" -le 20 ] && [ "$battery" -gt 5 ] && [ "$warned_low" = false ]; then
            notify-send -u normal -i battery-low \
                "Battery Low" "Battery is at ${battery}%."
            warned_low=true
        fi
    else
        warned_low=false
        warned_critical=false
    fi
    if [ "$battery" -le 25 ]; then
        sleep 60
    else
        sleep 300
    fi
done
