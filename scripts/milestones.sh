#!/usr/bin/env bash
# JSON array of upcoming milestones (soonest first), each {name, days, date, overdue}.
# With --nearest, emit only the single nearest one as an object.
dir="$(cd "$(dirname "$0")" && pwd)"
cache="$("$dir/_fetch-milestones.sh")"
[ -f "$cache" ] || { [ "$1" = "--nearest" ] && echo '{"name":"","days":"","date":"","overdue":false}' || echo "[]"; exit 0; }

python3 - "$cache" "${1:-}" <<'PY'
import json, sys, datetime
cache, mode = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
try:
    data = json.load(open(cache))
except Exception:
    data = {"milestones": []}
today = datetime.date.today()
def d(m): return datetime.date.fromisoformat(m["target"][:10])
ms = sorted([m for m in data.get("milestones", []) if m.get("target")], key=d)
def row(m):
    days = (d(m) - today).days
    return {"name": m["name"], "days": days, "date": m["target"][:10], "overdue": days < 0}
future = [m for m in ms if d(m) >= today]
if mode == "--nearest":
    pick = future[0] if future else (ms[-1] if ms else None)
    print(json.dumps(row(pick) if pick else {"name": "", "days": "", "date": "", "overdue": False}))
else:
    # show upcoming, capped at 6 for the dashboard row
    print(json.dumps([row(m) for m in future[:6]]))
PY
