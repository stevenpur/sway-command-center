#!/usr/bin/env bash
# Append "- [ ] <args>" under "## Tasks" in the note. Called by the dashboard's
# inline input (onaccept passes the typed text as arguments).
f="$HOME/notes/command-center.md"
[ -f "$f" ] || exit 0
task="$*"
task="$(printf '%s' "$task" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
[ -z "$task" ] && exit 0

TASK="$task" awk '
  intask && /^##[[:space:]]/ { print "- [ ] " ENVIRON["TASK"]; intask=0 }
  { print }
  /^##[[:space:]]+Tasks[[:space:]]*$/ { intask=1 }
  END { if (intask) print "- [ ] " ENVIRON["TASK"] }
' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
