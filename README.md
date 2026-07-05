# Command Center

A day-at-a-glance [eww](https://github.com/elkowar/eww) setup for **Sway**: an
always-on top strip that doubles as a full status bar, plus a toggleable
dashboard with today's focus, tasks, an iPhone-style calendar timeline, and
milestone countdowns. Gruvbox-themed.

## Surfaces

**Strip** (always on, top layer — visible even over fullscreen windows):

```
[1][2]  ★ today's focus        next meeting        🔊 📶 cpu mem disk 🔋  date  time  ⏳ 42d  [tray]
```

- Clickable **workspaces** (live via Sway IPC)
- **Focus** headline (from a markdown file)
- **Next meeting** (Google Calendar)
- **Status cluster** — volume · wifi (click → Wi-Fi picker) · cpu · memory ·
  disk · battery (click → time-remaining) — reusing i3blocks icons/colors
- **Milestone countdown** + clock + date + system tray

**Dashboard** (`Mod1+g` to toggle, `Mod1+Shift+g` to force-close everything):

- Today's focus (hero)
- Tasks — live markdown checkboxes, click to toggle
- Timeline — a vertical day view with events placed by time and a thin "now"
  line that stays centred as the day scrolls past
- Milestone chips

## Data sources

| Widget            | Source                                                            |
|-------------------|-------------------------------------------------------------------|
| Focus / tasks     | `~/notes/command-center.md` (`## Focus`, `## Tasks` checkboxes)    |
| Calendar          | Google Calendar via `scripts/agenda-refresh.py`                   |
| Milestones        | a raw `milestones.json` URL (see **Config**)                      |
| Workspaces        | Sway IPC (`scripts/workspaces.py`, persistent socket)             |
| Status cluster    | fast kernel reads + a few i3blocks scripts                        |

## Dependencies

- **eww** (built with the wayland feature) on `PATH`
- Build/runtime libs (Debian/Ubuntu/Mint): `libgtk-3-dev libgtk-layer-shell-dev
  libdbusmenu-gtk3-dev libpango1.0-dev libgdk-pixbuf-2.0-dev`
- `jq`, `fuzzel` (Wi-Fi picker), `grim` (optional), a FontAwesome font (status
  icons), `nmcli` (NetworkManager)
- Python venv for the calendar/timeline scripts:
  ```sh
  python3 -m venv venv && venv/bin/pip install -r requirements.txt
  ```

## Install

1. Clone into `~/.config/eww/command-center` (scripts use absolute paths under
   that location — adjust if you clone elsewhere).
2. Create the venv (above).
3. **Config:** `cp scripts/config.example.sh scripts/config.sh` and set
   `MILESTONES_URL` (or leave empty to disable the countdown).
4. **Calendar:** `agenda-refresh.py` expects a Google OAuth desktop client +
   token with `calendar` scope (it reuses `~/.calendar-mcp/`; point it at your
   own if different). Until configured, the timeline shows sample events from
   `scripts/sample-agenda.json`.
5. **Focus/tasks file:** create `~/notes/command-center.md` with `## Focus` and
   `## Tasks` (markdown `- [ ]` checkboxes) sections.
6. **systemd** (keeps it alive, auto-starts, survives crashes):
   ```sh
   cp eww-command-center.service ~/.config/systemd/user/   # adjust paths inside
   systemctl --user daemon-reload
   systemctl --user enable --now eww-command-center.service
   ```
7. **Sway** (`~/.config/sway/config`):
   ```
   # import SWAYSOCK so the systemd service can talk to Sway
   exec systemctl --user import-environment WAYLAND_DISPLAY SWAYSOCK
   exec_always systemctl --user restart eww-command-center.service
   bindsym Mod1+g       exec eww -c ~/.config/eww/command-center open --toggle dashboard
   bindsym Mod1+Shift+g exec eww -c ~/.config/eww/command-center close-all
   bindsym Mod1+n       exec ~/.config/eww/command-center/scripts/capture.sh
   bindsym Mod1+p       exec ~/.config/eww/command-center/scripts/pomodoro.sh toggle
   ```

## Pomodoro

Click your focus in the strip, or press `Mod1+p`, to start a 25-min block — a
countdown pill shows in the strip (red = work). At the end it notifies and rolls
into a 5-min break (green). Toggle again to stop. State survives eww restarts.

## Quick capture

`Mod1+n` pops a fuzzel prompt from anywhere and appends a timestamped line to
today's daily note under `## Captures`. Tasks can also be added inline from the
dashboard's task input (Enter appends `- [ ]` under `## Tasks`).

## Gotchas (learned the hard way)

- **Never `pkill eww`** — it bypasses systemd's cgroup cleanup and orphans the
  listener processes. Always `systemctl --user restart eww-command-center.service`.
- **Status scripts must stay fast (<~100ms).** eww's async runtime is shared;
  a slow poll script (e.g. `mpstat 1 1`, a wifi scan) starves the workspace
  listener and makes workspace switching lag. cpu/wifi here use instant kernel
  reads (`/proc/stat`, `/proc/net/wireless`) for that reason.
- **Overlay layer, `focusable false`.** The strip/dashboard render above
  fullscreen windows; keeping them non-focusable avoids ever grabbing the
  keyboard.
