#!/bin/bash
set -uo pipefail

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

status=0
for build in /usr/lib/modules/*/build; do
  [ -d "$build" ] || continue
  [ -f "$build/Makefile" ] || continue
  kver=$(basename "$(dirname "$build")")
  if ! /usr/local/bin/asus-fnlock-build-module "$kver"; then
    echo "asus-fnlock-rebuild-all: failed for $kver" >&2
    status=1
  fi
done
exit "$status"
