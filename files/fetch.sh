#!/bin/sh
# fetch.sh URL DEST SIZE SHA256 OWNER - resumable download, verified before use
set -eu
url=$1 dest=$2 size=$3 sha=$4 owner=$5
part=$dest.part

[ "$(stat -c %s "$dest" 2>/dev/null || echo 0)" = "$size" ] && exit 0

if [ "$(stat -c %s "$part" 2>/dev/null || echo 0)" != "$size" ]; then
  n=0
  until curl -fsSL -C - -o "$part" "$url"; do
    n=$((n + 1))
    [ "$n" -lt 10 ] || { echo "Download failed: $url" >&2; exit 1; }
    sleep 5
  done
fi

if ! echo "$sha  $part" | sha256sum -c - >/dev/null; then
  rm -f "$part"
  echo "Checksum mismatch, removed: $part" >&2
  exit 1
fi
chown "$owner" "$part"
mv "$part" "$dest"
echo downloaded
