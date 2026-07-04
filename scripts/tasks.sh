#!/usr/bin/env bash
# Emit the task checkboxes under "## Tasks" as a JSON array: [{done, text}, ...]
f="$HOME/notes/command-center.md"
[ -f "$f" ] || { echo "[]"; exit 0; }
awk '/^## Tasks/{flag=1;next} /^## /{flag=0} flag' "$f" \
  | grep -E '^[[:space:]]*- \[[ xX]\]' \
  | jq -R -s -c '
      split("\n")
      | map(select(length > 0))
      | map({
          done: test("^\\s*- \\[[xX]\\]"),
          text: (sub("^\\s*- \\[[ xX]\\]\\s*"; ""))
        })'
