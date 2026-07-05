#!/usr/bin/env bash
# Pomodoro timer. State: "$STATE" holds "<mode> <end_epoch>" (mode = work|break).
#   pomodoro.sh start|stop|toggle   — control
#   pomodoro.sh status              — JSON for eww (polled every 1s)
# On a block's end, `status` fires one notification and auto-transitions
# (work -> 5-min break -> idle). Fast: only date + a tiny file read.
STATE="$HOME/.cache/command-center/pomodoro"
WORK=$((25 * 60))
BREAK=$((5 * 60))
now=$(date +%s)
mkdir -p "$(dirname "$STATE")"

start() { echo "work $((now + WORK))" > "$STATE"; }
stop()  { rm -f "$STATE"; }
notify() { command -v notify-send >/dev/null && notify-send "$1" "$2"; }

case "${1:-status}" in
  start)  start ;;
  stop)   stop ;;
  toggle) if [ -f "$STATE" ]; then stop; else start; fi ;;
  status)
    [ -f "$STATE" ] || { echo '{"active":false,"mode":"","text":""}'; exit 0; }
    read -r mode end < "$STATE"
    rem=$(( end - now ))
    if [ "$rem" -le 0 ]; then
      if [ "$mode" = "work" ]; then
        notify "🍅 Focus block done" "Take a 5-minute break"
        echo "break $((now + BREAK))" > "$STATE"
        mode=break; rem=$BREAK
      else
        notify "☕ Break over" "Back to focus"
        stop
        echo '{"active":false,"mode":"","text":""}'; exit 0
      fi
    fi
    printf '{"active":true,"mode":"%s","text":"%02d:%02d"}\n' "$mode" "$((rem/60))" "$((rem%60))"
    ;;
esac
