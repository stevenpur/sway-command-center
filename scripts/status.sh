#!/usr/bin/env bash
# Status cluster for the strip. Emits one JSON object:
#   {volume:{i,t,c}, wifi:{...}, ...}  (i=icon glyph, t=text, c=color)
# IMPORTANT: everything here must be FAST (<~50ms). Slow modules (cpu's
# `mpstat 1 1`, wifi's scan) block eww's async runtime and stall the workspace
# listener, so cpu/wifi are computed with instant kernel reads instead of the
# i3blocks scripts. memory/disk/battery/volume are fast and reused as-is.
CFGI="$HOME/.config/i3blocks/config"
S="$HOME/.config/i3blocks/scripts"

icon() { awk -v b="[$1]" 'f && /^label=/{sub(/^label=/,""); print; exit} $0==b{f=1}' "$CFGI"; }

# reuse a fast i3blocks script: first line = text, third line = color
blk() {
  local out t c
  out="$("$2" 2>/dev/null)"
  t="$(sed -n 1p <<<"$out")"; c="$(sed -n 3p <<<"$out")"
  jq -cn --arg i "$(icon "$1")" --arg t "$t" --arg c "$c" '{i:$i,t:$t,c:$c}'
}

# instant CPU %: delta of busy/total jiffies since the last poll (cached in /tmp)
cpu_pct() {
  local prev="/tmp/cc-cpu-prev" u n s idle io irq sirq steal total busy pt pb dt db
  read -r _ u n s idle io irq sirq steal _ < /proc/stat
  total=$((u+n+s+idle+io+irq+sirq+steal)); busy=$((total-idle-io))
  if [ -r "$prev" ]; then read -r pt pb < "$prev"; else pt=0; pb=0; fi
  echo "$total $busy" > "$prev"
  dt=$((total-pt)); db=$((busy-pb))
  if [ "$dt" -gt 0 ]; then echo "$((100*db/dt))%"; else echo "0%"; fi
}

# instant Wi-Fi signal: link quality from /proc/net/wireless (no scan)
wifi_sig() {
  awk 'NR>2 && ($3+0)>0 {printf "%d%%", ($3/70.0)*100; exit}' /proc/net/wireless 2>/dev/null
}

cpu_json="$(jq -cn --arg i "$(icon cpu)"  --arg t "$(cpu_pct)"  '{i:$i,t:$t,c:""}')"
wifi_json="$(jq -cn --arg i "$(icon wifi)" --arg t "$(wifi_sig)" '{i:$i,t:$t,c:""}')"

jq -cn \
  --argjson volume  "$(blk volume /usr/share/i3blocks/volume)" \
  --argjson wifi    "$wifi_json" \
  --argjson cpu     "$cpu_json" \
  --argjson memory  "$(blk memory  "$S/memory")" \
  --argjson disk    "$(blk disk    "$S/disk")" \
  --argjson battery "$(blk battery "$S/battery")" \
  '{volume:$volume,wifi:$wifi,cpu:$cpu,memory:$memory,disk:$disk,battery:$battery}'
