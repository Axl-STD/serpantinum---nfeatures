#!/bin/sh
interval="${1:-2}"
gpu=""
for p in /sys/bus/pci/devices/*; do
  [ "$(cat "$p/vendor" 2>/dev/null)" = 0x10de ] || continue
  case "$(cat "$p/class" 2>/dev/null)" in 0x0300*|0x0302*) gpu="$p"; break;; esac
done
cf=""; gf=""
for l in /sys/class/hwmon/hwmon*/fan*_label; do
  [ -r "$l" ] || continue
  case "$(cat "$l")" in cpu_fan) cf="${l%_label}_input";; gpu_fan) gf="${l%_label}_input";; esac
done
num() { case "$1" in ""|*[!0-9.]*) echo null;; *) echo "$1";; esac; }
has=false; [ -n "$gpu" ] && has=true
while :; do
  u=""; t=""; asleep=false
  if [ -n "$gpu" ]; then
    # Querying a runtime-suspended dGPU would wake it up and drain the battery.
    if [ "$(cat "$gpu/power/runtime_status" 2>/dev/null)" = suspended ]; then
      asleep=true
    else
      out=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits -i 0 2>/dev/null)
      u=$(echo "$out" | cut -d, -f1 | tr -d ' ')
      t=$(echo "$out" | cut -d, -f2 | tr -d ' ')
    fi
  fi
  c=""; g=""
  [ -n "$cf" ] && c=$(cat "$cf" 2>/dev/null)
  [ -n "$gf" ] && g=$(cat "$gf" 2>/dev/null)
  printf '{"hasGpu":%s,"asleep":%s,"gpu":%s,"gpuTemp":%s,"cpuFan":%s,"gpuFan":%s}\n' \
    "$has" "$asleep" "$(num "$u")" "$(num "$t")" "$(num "$c")" "$(num "$g")"
  sleep "$interval"
done
