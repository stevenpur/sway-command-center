#!/usr/bin/env python3
"""iPhone-widget-style day timeline layout.

Design that avoids GTK margin-drift: the base is a UNIFORM fixed-height hour
grid (one row per hour, each exactly HOUR_PX tall). Events and the "now" line
are placed as INDEPENDENT overlay layers with absolute top offsets computed
against that predictable grid height — no cumulative stacking.

Input : JSON array of {"time"|"start":"HH:MM","end"?:"HH:MM","title":...},
        from arg path or ~/.cache/command-center/agenda.json.
Output: {
  "hour_px": int, "height": int,
  "now_top": px, "now_label": "HH:MM", "connected": bool,
  "rows":   [{"label": "9 AM"}, ...],                 # one per hour (the grid)
  "events": [{"top": px, "h": px, "time": "HH:MM", "title": "..."}]
}
"""
import json
import os
import sys
from datetime import datetime

CACHE = os.path.expanduser("~/.cache/command-center/agenda.json")
HOUR_PX = 40
DEFAULT_DUR = 45
MIN_HOURS = 6
PAD_MIN = 30


def to_min(hhmm):
    h, m = hhmm.split(":")
    return int(h) * 60 + int(m)


def load_events(path):
    try:
        data = json.load(open(path))
    except Exception:
        return [], False
    if not isinstance(data, list):
        return [], False
    if len(data) == 1 and data[0].get("time", "") == "" and (
        "not connected" in data[0].get("title", "").lower()
        or "failed" in data[0].get("title", "").lower()
    ):
        return [], False
    evs = []
    for e in data:
        start = e.get("start") or e.get("time") or ""
        if not start:
            continue
        s = to_min(start)
        end = e.get("end")
        en = to_min(end) if end else s + DEFAULT_DUR
        evs.append({"s": s, "e": max(en, s + 15), "title": e.get("title", "")})
    evs.sort(key=lambda x: x["s"])
    return evs, True


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else CACHE
    evs, connected = load_events(path)
    now = datetime.now()
    now_min = now.hour * 60 + now.minute

    # Window is centered on "now": HALF_H hours of past above, a touch more
    # ahead below. The day scrolls past a (near-)centered now-line.
    # Window centered on "now": HALF_H hours above, a touch more below. NOT
    # clamped to the day — it may run before midnight or past it, so the now-line
    # stays centred at any hour (hour labels wrap via % 24 below).
    HALF_H = 3
    start_h = now.hour - HALF_H          # may be negative (previous day)
    end_h = now.hour + HALF_H + 1        # may be > 24 (next day)
    w_start = start_h * 60               # minutes from today's midnight (may be < 0)
    n_hours = end_h - start_h
    height = n_hours * HOUR_PX

    def y(m):
        return round((m - w_start) / 60.0 * HOUR_PX, 1)

    # Grid rows = hour labels only (uniform, the size anchor).
    rows = []
    for h in range(start_h, end_h):
        hh = h % 24
        rows.append({"label": f"{(hh % 12) or 12} {'AM' if hh < 12 else 'PM'}"})

    # Events as a single gap-stacked column over the grid, so multi-hour blocks
    # extend down naturally (no per-cell clipping). `delta` = top margin from the
    # previous block's bottom; `h` = block height (>= MIN_EV_PX so text fits).
    MIN_EV_PX = 20
    events = []
    prev_bottom = 0.0
    for e in evs:
        if not (w_start <= e["s"] < end_h * 60):
            continue  # outside the visible window
        top = y(e["s"])
        h_eff = max(MIN_EV_PX, round((e["e"] - e["s"]) / 60.0 * HOUR_PX, 1))
        delta = round(max(0.0, top - prev_bottom), 1)
        events.append({
            "delta": delta, "h": h_eff,
            "time": f"{(e['s']//60)%24:02d}:{e['s']%60:02d}",
            "title": e["title"],
        })
        prev_bottom = prev_bottom + delta + h_eff

    print(json.dumps({
        "hour_px": HOUR_PX,
        "height": height,
        "now_top": max(0.0, min(float(height), y(now_min))),
        "now_label": f"{now.hour:02d}:{now.minute:02d}",
        "connected": connected,
        "rows": rows,
        "events": events,
    }))


if __name__ == "__main__":
    main()
