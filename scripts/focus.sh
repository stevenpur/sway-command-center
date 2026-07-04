#!/usr/bin/env bash
# First non-empty line under "## Focus" in the command-center note.
f="$HOME/notes/command-center.md"
[ -f "$f" ] || { echo ""; exit 0; }
awk '/^## Focus/{flag=1;next} /^## /{flag=0} flag' "$f" \
  | grep -v '^[[:space:]]*$' \
  | head -1 \
  | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
