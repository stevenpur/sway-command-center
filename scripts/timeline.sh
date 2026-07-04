#!/usr/bin/env bash
# TL data source: refresh today's Google Calendar events at most every 5 min,
# then emit the timeline layout. Cheap on most polls (just re-layout).
CFG="$HOME/.config/eww/command-center"
agenda="$HOME/.cache/command-center/agenda.json"
PY="$CFG/venv/bin/python"

if [ ! -f "$agenda" ] || [ $(( $(date +%s) - $(stat -c %Y "$agenda") )) -gt 300 ]; then
  "$PY" "$CFG/scripts/agenda-refresh.py" >/dev/null 2>&1
fi
"$PY" "$CFG/scripts/agenda-timeline.py"
