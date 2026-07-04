#!/usr/bin/env bash
# Refresh the milestones cache if older than 10 min. Prints the cache path.
# The milestones feed URL is kept out of version control: set MILESTONES_URL in
# scripts/config.sh (gitignored) — see config.example.sh. No URL => disabled.
cache="$HOME/.cache/command-center/milestones.json"
DIR="$(cd "$(dirname "$0")" && pwd)"
[ -f "$DIR/config.sh" ] && . "$DIR/config.sh"
url="${MILESTONES_URL:-}"
[ -z "$url" ] && exit 0            # milestones disabled when no URL configured

mkdir -p "$(dirname "$cache")"
if [ ! -f "$cache" ] || [ $(( $(date +%s) - $(stat -c %Y "$cache") )) -gt 600 ]; then
  if curl -fsS --max-time 8 "$url" -o "$cache.tmp"; then
    mv "$cache.tmp" "$cache"
  else
    rm -f "$cache.tmp"
  fi
fi
echo "$cache"
