#!/bin/bash
set -euo pipefail

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

SRC=${ASUS_FNLOCK_SRC:-/usr/local/src/asus-fnlock/module}
KVER=${1:-$(uname -r)}
BUILD=/usr/lib/modules/$KVER/build
UPDATE_DIR=/usr/lib/modules/$KVER/updates

if [ ! -d "$BUILD" ]; then
  echo "asus-fnlock-build-module: kernel headers for $KVER not found at $BUILD" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cp "$SRC/Makefile" "$SRC/asus-wmi.c" "$SRC/asus-wmi.h" "$tmp/"
if ! make -C "$BUILD" M="$tmp" modules >"$tmp/build.log" 2>&1; then
  cat "$tmp/build.log" >&2
  echo "asus-fnlock-build-module: build failed for $KVER" >&2
  exit 1
fi
if [ ! -f "$tmp/asus-wmi.ko" ]; then
  echo "asus-fnlock-build-module: build produced no asus-wmi.ko for $KVER" >&2
  exit 1
fi

mkdir -p "$UPDATE_DIR"
rm -f "$UPDATE_DIR/asus-wmi.ko" "$UPDATE_DIR/asus-wmi.ko.zst"
if command -v zstd >/dev/null 2>&1; then
  zstd -q -f "$tmp/asus-wmi.ko" -o "$UPDATE_DIR/asus-wmi.ko.zst"
  chmod 0644 "$UPDATE_DIR/asus-wmi.ko.zst"
else
  install -m 0644 "$tmp/asus-wmi.ko" "$UPDATE_DIR/asus-wmi.ko"
fi
depmod -a "$KVER"

echo "Installed patched asus-wmi for $KVER in $UPDATE_DIR"
