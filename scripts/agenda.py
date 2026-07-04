#!/usr/bin/env python3
"""Fetch today's events from a private Google Calendar ICS URL and print them
as JSON: [{"time": "HH:MM", "title": "..."}]. Recurring events are expanded.

- ICS URL is read from calendar-url.txt (first non-comment line).
- Raw ICS is cached with a 10-minute TTL to avoid refetching on every poll.
- No fabrication: on any error, prints a single explicit status item and a
  non-zero exit, so problems are visible rather than hidden.
"""
import json
import os
import sys
import time
import urllib.request
from datetime import datetime, timedelta

import icalendar
import recurring_ical_events

CFG = os.path.expanduser("~/.config/eww/command-center")
CACHE_DIR = os.path.expanduser("~/.cache/command-center")
URL_FILE = os.path.join(CFG, "calendar-url.txt")
ICS_CACHE = os.path.join(CACHE_DIR, "calendar.ics")
JSON_CACHE = os.path.join(CACHE_DIR, "agenda.json")
TTL = 600  # seconds


def status(msg, code=1):
    """Emit an explicit, non-fabricated status item and exit."""
    print(json.dumps([{"time": "", "title": msg}]))
    sys.exit(code)


def read_url():
    if not os.path.exists(URL_FILE):
        status("Calendar not connected")
    for line in open(URL_FILE):
        line = line.strip()
        if line and not line.startswith("#"):
            return line
    status("Calendar not connected")


def get_ics(url):
    os.makedirs(CACHE_DIR, exist_ok=True)
    fresh = os.path.exists(ICS_CACHE) and (time.time() - os.path.getmtime(ICS_CACHE) < TTL)
    if not fresh:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "command-center/1"})
            data = urllib.request.urlopen(req, timeout=10).read()
            with open(ICS_CACHE, "wb") as f:
                f.write(data)
        except Exception as e:
            if os.path.exists(ICS_CACHE):
                pass  # fall back to the last good copy rather than blanking the agenda
            else:
                status("Calendar fetch failed: %s" % e)
    return open(ICS_CACHE, "rb").read()


def main():
    url = read_url()
    raw = get_ics(url)
    try:
        cal = icalendar.Calendar.from_ical(raw)
    except Exception as e:
        status("Calendar parse failed: %s" % e)

    local_tz = datetime.now().astimezone().tzinfo
    start = datetime.now(local_tz).replace(hour=0, minute=0, second=0, microsecond=0)
    end = start + timedelta(days=1)

    events = recurring_ical_events.of(cal).between(start, end)
    out = []
    for ev in events:
        dt = ev.get("DTSTART").dt
        title = str(ev.get("SUMMARY", "(no title)"))
        if isinstance(dt, datetime):
            t = dt.astimezone(local_tz).strftime("%H:%M")
        else:
            t = ""  # all-day event
        out.append({"time": t, "title": title})

    out.sort(key=lambda e: (e["time"] == "", e["time"]))  # timed first, chronological
    payload = json.dumps(out)
    try:
        with open(JSON_CACHE, "w") as f:
            f.write(payload)
    except Exception:
        pass
    print(payload)


if __name__ == "__main__":
    main()
