#!/bin/bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "install.sh: run as root" >&2
  exit 1
fi

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
DEST_SRC=/usr/local/src/asus-fnlock
STATE_DIR=/var/lib/asus-fnlock
STATE=$STATE_DIR/state
SYS=/sys/devices/platform/asus-nb-wmi/fnlock

install -d "$DEST_SRC/module" /usr/local/bin /etc/systemd/system /etc/pacman.d/hooks "$STATE_DIR"

install -m 0644 "$SRC_DIR/module/Makefile" "$SRC_DIR/module/asus-wmi.c" "$SRC_DIR/module/asus-wmi.h" "$DEST_SRC/module/"
install -m 0755 "$SRC_DIR/scripts/build-module.sh" /usr/local/bin/asus-fnlock-build-module
install -m 0755 "$SRC_DIR/scripts/rebuild-all.sh" /usr/local/bin/asus-fnlock-rebuild-all
install -m 0755 "$SRC_DIR/scripts/asus-fnlock-restore" /usr/local/bin/asus-fnlock-restore
install -m 0755 "$SRC_DIR/scripts/asus-fnlock-watch" /usr/local/bin/asus-fnlock-watch
install -m 0755 "$SRC_DIR/scripts/asus-fnlock-save" /usr/local/bin/asus-fnlock-save
install -m 0644 "$SRC_DIR/systemd/asus-fnlock-restore.service" /etc/systemd/system/asus-fnlock-restore.service
install -m 0644 "$SRC_DIR/systemd/asus-fnlock-persist.service" /etc/systemd/system/asus-fnlock-persist.service
install -m 0644 "$SRC_DIR/systemd/90-asus-fnlock.hook" /etc/pacman.d/hooks/90-asus-fnlock.hook

# Keep the static fallback in line with fn-lock ON (F1-F12), while the saved
# state below is what the restore service applies at boot.
if [ -f /etc/modprobe.d/omarchy-toprow.conf ]; then
  sed -i -E 's/^[[:space:]]*options[[:space:]]+asus_wmi[[:space:]]+fnlock_default=.*/options asus_wmi fnlock_default=1/' /etc/modprobe.d/omarchy-toprow.conf
fi

# First install starts with Fn lock ON, matching the state the user had before
# reboot. On a reinstall, keep an existing state, or read the live state.
if [ -f "$STATE" ]; then
  :
elif [ -e "$SYS" ]; then
  cat "$SYS" >"$STATE"
else
  printf '1\n' >"$STATE"
fi
chmod 0644 "$STATE"

/usr/local/bin/asus-fnlock-build-module "$(uname -r)"

systemctl daemon-reload
systemctl enable asus-fnlock-restore.service asus-fnlock-persist.service

# Reload the driver now when possible; otherwise it takes effect on next boot.
if lsmod | grep -q '^asus_wmi '; then
  modprobe -r asus_nb_wmi asus_armoury asus_wmi 2>/dev/null || true
  if ! modprobe asus_nb_wmi 2>/dev/null; then
    echo "install.sh: patched module failed to load; restoring stock module" >&2
    rm -f "/usr/lib/modules/$(uname -r)/updates/asus-wmi.ko" "/usr/lib/modules/$(uname -r)/updates/asus-wmi.ko.zst"
    depmod -a "$(uname -r)"
    modprobe asus_nb_wmi 2>/dev/null || true
  fi
  modprobe asus_armoury 2>/dev/null || true
fi

for _ in $(seq 1 50); do
  [ -e "$SYS" ] && break
  sleep 0.1
done

if [ -e "$SYS" ]; then
  systemctl restart asus-fnlock-restore.service
  systemctl restart asus-fnlock-persist.service
  echo "Patched asus-wmi is active. Fn lock state: $(cat "$SYS"), saved state: $(cat "$STATE")"
else
  echo "Patched asus-wmi is installed for the next boot. Reboot to activate it."
fi

# The initramfs includes asus-wmi, so it must carry the patched module too.
if command -v omarchy-boot-rebuild >/dev/null 2>&1; then
  echo "Rebuilding boot images..."
  omarchy-boot-rebuild
  echo "Boot images rebuilt."
fi
