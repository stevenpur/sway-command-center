#!/usr/bin/env bash
# deflisten source for the workspace list: emit on start and on every change.
# Ensure SWAYSOCK is set even when launched from a bare systemd environment.
export SWAYSOCK="${SWAYSOCK:-$(echo /run/user/$(id -u)/sway-ipc.*.sock | tr ' ' '\n' | head -1)}"
emit() {
  swaymsg -t get_workspaces 2>/dev/null \
    | jq -c '[.[] | {num: .num, name: .name, focused: .focused, urgent: .urgent}]'
}
emit
# -m keeps it streaming (otherwise swaymsg exits after the first event); the
# payload must be a JSON array (NOT `-t workspace`, which is invalid).
stdbuf -oL swaymsg -t subscribe -m '["workspace"]' 2>/dev/null | while read -r _; do
  emit
done
