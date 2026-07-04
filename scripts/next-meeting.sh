#!/usr/bin/env bash
# The next event today whose start time is >= now, as {time, title}.
cache="$HOME/.cache/command-center/agenda.json"
if [ ! -f "$cache" ] || ! jq -e . "$cache" >/dev/null 2>&1; then
  echo '{"time":"","title":"—"}'
  exit 0
fi
now="$(date +%H:%M)"
jq -c --arg now "$now" '
  [ .[] | select(.time != "" and .time >= $now) ]
  | if length > 0 then .[0] | {time, title} else {time:"", title:"No more today"} end
' "$cache"
