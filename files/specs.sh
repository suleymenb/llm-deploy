#!/bin/sh
# Prints this machine's specs as JSON. Sizes are in GB (10^9 bytes).
home=$1

ram=$(awk '/^MemTotal:/ {printf "%.1f", $2 * 1024 / 1e9}' /proc/meminfo)

# Respect container/VM limits when they are lower than the host's memory
limit=$(cat /sys/fs/cgroup/memory.max 2>/dev/null)
case "$limit" in
  '' | max) ;;
  *) ram=$(awk -v a="$ram" -v b="$limit" 'BEGIN {b /= 1e9; printf "%.1f", (b < a) ? b : a}') ;;
esac

nvidia=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null |
  awk '$1 ~ /^[0-9]+$/ {s += $1} END {print s * 1048576}')
amd=$(cat /sys/class/drm/card*/device/mem_info_vram_total 2>/dev/null | awk '{s += $1} END {print s + 0}')
vram=$(awk -v a="${nvidia:-0}" -v b="${amd:-0}" 'BEGIN {printf "%.1f", (a + b) / 1e9}')

no_driver=false
if ! nvidia-smi >/dev/null 2>&1; then
  for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] || continue
    case "$(cat "$d/class")" in 0x03*) no_driver=true ;; esac
  done
fi

# Files we already downloaded count as available, so a re-run picks the same model
path=$home
while [ ! -d "$path" ]; do path=$(dirname "$path"); done
free=$(df -Pk "$path" | awk 'NR == 2 {print $4}')
used=$(du -sk "$home/models" 2>/dev/null | awk '{print $1}')
disk=$(awk -v a="$free" -v b="${used:-0}" 'BEGIN {printf "%.1f", (a + b) * 1024 / 1e9}')

printf '{"cpus": %s, "ram_gb": %s, "vram_gb": %s, "disk_gb": %s, "nvidia_no_driver": %s}\n' \
  "$(nproc)" "$ram" "$vram" "$disk" "$no_driver"
