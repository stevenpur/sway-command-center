#!/usr/bin/env python3
"""Fetch today's Google Calendar events using the existing gcal-MCP credentials
and write them to ~/.cache/command-center/agenda.json.

Reuses ~/.calendar-mcp/ (read-only): the Desktop OAuth client + a saved refresh
token with `calendar` scope. Refreshed access tokens are cached in our own file
so the MCP's credentials.json is never modified. No fabrication: on error the
existing agenda.json is left untouched and a message is printed to stderr.
"""
import json
import os
import sys
from datetime import datetime, timedelta

from google.oauth2.credentials import Credentials
from google.auth.transport.requests import Request
from googleapiclient.discovery import build

MCP = os.path.expanduser("~/.calendar-mcp")
KEYS = os.path.join(MCP, "gcp-oauth.keys.json")
MCP_TOKEN = os.path.join(MCP, "credentials.json")
CACHE_DIR = os.path.expanduser("~/.cache/command-center")
CACHE_TOKEN = os.path.join(CACHE_DIR, "gcal-token.json")
AGENDA = os.path.join(CACHE_DIR, "agenda.json")
CALENDAR_ID = "primary"


def die(msg):
    print(msg, file=sys.stderr)
    sys.exit(1)


def main():
    os.makedirs(CACHE_DIR, exist_ok=True)
    try:
        keys = json.load(open(KEYS))["installed"]
    except Exception as e:
        die(f"cannot read OAuth client keys: {e}")

    # Prefer our cached token; fall back to the MCP's (for the refresh_token).
    src = CACHE_TOKEN if os.path.exists(CACHE_TOKEN) else MCP_TOKEN
    try:
        tok = json.load(open(src))
    except Exception as e:
        die(f"cannot read token ({src}): {e}")

    creds = Credentials(
        token=tok.get("access_token"),
        refresh_token=tok.get("refresh_token"),
        token_uri=keys.get("token_uri", "https://oauth2.googleapis.com/token"),
        client_id=keys["client_id"],
        client_secret=keys["client_secret"],
        scopes=[tok.get("scope", "https://www.googleapis.com/auth/calendar").split()[0]],
    )
    try:
        creds.refresh(Request())  # mint a fresh access token from the refresh token
    except Exception as e:
        die(f"token refresh failed: {e}")

    # Persist the refreshed token to OUR cache (never touch the MCP file).
    try:
        json.dump({
            "access_token": creds.token,
            "refresh_token": creds.refresh_token,
            "scope": " ".join(creds.scopes or []),
            "token_type": "Bearer",
            "expiry_date": int(creds.expiry.timestamp() * 1000) if creds.expiry else 0,
        }, open(CACHE_TOKEN, "w"))
        os.chmod(CACHE_TOKEN, 0o600)
    except Exception:
        pass

    local_tz = datetime.now().astimezone().tzinfo
    start = datetime.now(local_tz).replace(hour=0, minute=0, second=0, microsecond=0)
    end = start + timedelta(days=1)

    try:
        service = build("calendar", "v3", credentials=creds, cache_discovery=False)
        items = service.events().list(
            calendarId=CALENDAR_ID,
            timeMin=start.isoformat(),
            timeMax=end.isoformat(),
            singleEvents=True,
            orderBy="startTime",
            maxResults=50,
        ).execute().get("items", [])
    except Exception as e:
        die(f"calendar fetch failed: {e}")

    out = []
    for ev in items:
        s = ev.get("start", {})
        e = ev.get("end", {})
        title = ev.get("summary", "(no title)")
        if "dateTime" in s:  # timed event
            sd = datetime.fromisoformat(s["dateTime"]).astimezone(local_tz)
            ed = datetime.fromisoformat(e["dateTime"]).astimezone(local_tz) if e.get("dateTime") else sd
            out.append({
                "start": sd.strftime("%H:%M"),
                "end": ed.strftime("%H:%M"),
                "time": sd.strftime("%H:%M"),
                "title": title,
            })
        # all-day events are skipped for the timeline (no time slot)

    out.sort(key=lambda x: x["start"])
    with open(AGENDA, "w") as f:
        json.dump(out, f)
    print(f"wrote {len(out)} events", file=sys.stderr)


if __name__ == "__main__":
    main()
