#!/usr/bin/env bash
# Today's events as JSON: [{time, title}, ...] — via the ICS parser (venv).
# The parser handles caching, recurrence, and explicit error states.
CFG="$HOME/.config/eww/command-center"
"$CFG/venv/bin/python" "$CFG/scripts/agenda.py" 2>/dev/null
