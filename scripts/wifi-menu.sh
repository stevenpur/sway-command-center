#!/usr/bin/env bash
# Wi-Fi picker via fuzzel: list networks, connect on selection, prompt for a
# password when the network is secured and not already known.
export PATH="/usr/local/bin:/usr/bin:/bin:$HOME/.local/bin"

# Build the menu: "SSID<TAB>signal% [lock] [✓ in-use]" — SSID first so we can
# recover it cleanly by cutting on the tab (SSIDs can't contain tabs).
menu="$(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null \
  | awk -F: '
      $2 != "" && !seen[$2]++ {
        mark = ($1 == "*") ? " ✓" : ""
        lock = ($4 != "" && $4 != "--") ? " 🔒" : ""
        printf "%s\t%s%% %s%s\n", $2, $3, lock, mark
      }')"
[ -z "$menu" ] && { notify-send "Wi-Fi" "No networks found"; exit 0; }

choice="$(printf '%s\n' "$menu" | fuzzel --dmenu --no-exit-on-keyboard-focus-loss --prompt 'Wi-Fi ❯ ')" || exit 0
ssid="$(cut -f1 <<<"$choice")"
[ -z "$ssid" ] && exit 0

notify() { notify-send "Wi-Fi" "$1"; }

if nmcli -t -f NAME connection show 2>/dev/null | grep -Fxq "$ssid"; then
  # Known network — just bring it up.
  nmcli connection up id "$ssid" >/dev/null 2>&1 \
    && notify "Connected to $ssid" || notify "Failed to connect to $ssid"
else
  sec="$(nmcli -t -f SSID,SECURITY device wifi list 2>/dev/null \
         | awk -F: -v s="$ssid" '$1==s{print $2; exit}')"
  if [ -n "$sec" ] && [ "$sec" != "--" ]; then
    pass="$(: | fuzzel --dmenu --no-exit-on-keyboard-focus-loss --password --prompt "Password for $ssid ❯ ")" || exit 0
    nmcli device wifi connect "$ssid" password "$pass" >/dev/null 2>&1 \
      && notify "Connected to $ssid" || notify "Failed to connect to $ssid"
  else
    nmcli device wifi connect "$ssid" >/dev/null 2>&1 \
      && notify "Connected to $ssid" || notify "Failed to connect to $ssid"
  fi
fi
