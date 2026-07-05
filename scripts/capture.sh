#!/usr/bin/env bash
# Quick capture: a global-keybind fuzzel prompt that appends a timestamped line
# to today's Obsidian daily note under a "## Captures" heading. Frictionless —
# reachable from anywhere, no dashboard needed. Overlay layer so it's never
# hidden behind other surfaces.
export PATH="/usr/local/bin:/usr/bin:/bin:$HOME/.local/bin"
note="$HOME/notes/$(date +%F).md"

text="$(: | fuzzel --dmenu --layer overlay --no-exit-on-keyboard-focus-loss --prompt 'Capture ❯ ')" || exit 0
text="$(printf '%s' "$text" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
[ -z "$text" ] && exit 0
line="- $(date +%H:%M) ${text}"

if [ -f "$note" ] && grep -q '^##[[:space:]]\+Captures' "$note"; then
  # append at the end of the existing "## Captures" section
  LINE="$line" awk '
    incap && /^##[[:space:]]/ { print ENVIRON["LINE"]; incap=0 }
    { print }
    /^##[[:space:]]+Captures[[:space:]]*$/ { incap=1 }
    END { if (incap) print ENVIRON["LINE"] }
  ' "$note" > "$note.tmp" && mv "$note.tmp" "$note"
else
  # create the section (and the file if needed)
  { [ -s "$note" ] && echo ""; echo "## Captures"; echo "$line"; } >> "$note"
fi

command -v notify-send >/dev/null && notify-send "Captured" "$text"
