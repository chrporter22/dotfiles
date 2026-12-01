#!/bin/sh
# Auto-detect and configure monitor layout for i3.
# - Sets the laptop screen (eDP) as primary.
# - Places the first connected HDMI output to the right of eDP.
# - Exits silently if xrandr is missing, no outputs are connected,
#   or no laptop screen is detected.

if ! command -v xrandr >/dev/null 2>&1; then
    exit 0
fi

xrandr_query=$(xrandr --query)
printf '%s\n' "$xrandr_query" | grep -q " connected" || exit 0

edp=$(printf '%s\n' "$xrandr_query" | awk '/^eDP/ && / connected/ {print $1; exit}')
hdmi=$(printf '%s\n' "$xrandr_query" | awk '/^HDMI/ && / connected/ {print $1; exit}')

[ -z "$edp" ] && exit 0

xrandr --output "$edp" --primary --auto

if [ -n "$hdmi" ]; then
    xrandr --output "$hdmi" --right-of "$edp" --auto
fi
