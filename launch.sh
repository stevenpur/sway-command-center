#!/usr/bin/env bash
# Ensure the eww daemon is up and the always-on strip is showing.
# Safe to call repeatedly (sway exec_always runs it on every reload).
# NOTE: this NEVER opens the dashboard — that is toggle-only via Mod1+g.
export PATH="$HOME/.local/bin:$PATH"
CFG="$HOME/.config/eww/command-center"

# Start the daemon if it isn't already running; otherwise reload config.
if ! eww -c "$CFG" ping >/dev/null 2>&1; then
  eww -c "$CFG" daemon >/dev/null 2>&1
  sleep 1
else
  eww -c "$CFG" reload >/dev/null 2>&1
fi

# Open the strip only if it isn't already open.
eww -c "$CFG" active-windows 2>/dev/null | grep -q '^strip:' \
  || eww -c "$CFG" open strip >/dev/null 2>&1
