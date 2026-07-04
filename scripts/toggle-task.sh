#!/usr/bin/env bash
# Toggle the Nth (0-based) task checkbox under "## Tasks" in the note.
# Usage: toggle-task.sh <index>
idx="$1"
f="$HOME/notes/command-center.md"
[ -f "$f" ] || exit 0
[[ "$idx" =~ ^[0-9]+$ ]] || exit 0

awk -v target="$idx" '
  /^## Tasks/ { intask=1; print; next }
  /^## / && intask { intask=0 }
  {
    if (intask && $0 ~ /^[[:space:]]*- \[[ xX]\]/) {
      if (n == target) {
        if ($0 ~ /- \[[xX]\]/) sub(/- \[[xX]\]/, "- [ ]")
        else                   sub(/- \[ \]/,   "- [x]")
      }
      n++
    }
    print
  }
' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
