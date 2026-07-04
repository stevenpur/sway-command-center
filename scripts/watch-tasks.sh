#!/usr/bin/env bash
# deflisten source for TASKS: emit the task JSON immediately, then re-emit
# within ~0.25s of any change to the note. Instant tick/untick feedback.
SDIR="$HOME/.config/eww/command-center/scripts"
last=""
while true; do
  cur="$("$SDIR/tasks.sh")"
  if [ "$cur" != "$last" ]; then
    printf '%s\n' "$cur"
    last="$cur"
  fi
  sleep 0.25
done
