#!/bin/bash
set -uo pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

SYS=/sys/devices/platform/asus-nb-wmi/fnlock
STATE=/var/lib/asus-fnlock/state

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
install -m 0755 "$SCRIPT_DIR/asus-fnlock-watch" /usr/local/bin/asus-fnlock-watch
systemctl restart asus-fnlock-persist.service
sleep 0.5

echo "initial: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

# Simulate Fn+Esc toggle down to 0 and check the watcher saves it.
printf '0\n' >"$SYS"
sleep 1.2
echo "after toggle 0: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

# Toggle back up to 1 and check the watcher saves it.
printf '1\n' >"$SYS"
sleep 1.2
echo "after toggle 1: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

# Simulate reboot restore with the watcher stopped.
systemctl stop asus-fnlock-persist.service

printf '0\n' >"$STATE"
printf '1\n' >"$SYS"
/usr/local/bin/asus-fnlock-restore
echo "restore saved 0: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

printf '1\n' >"$STATE"
printf '0\n' >"$SYS"
/usr/local/bin/asus-fnlock-restore
echo "restore saved 1: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

systemctl start asus-fnlock-persist.service
sleep 0.5
echo "final: sysfs=$(cat "$SYS") state=$(cat "$STATE")"

if grep -q 'asus-nb-wmi' /proc/modules && [ -e "$SYS" ]; then
  echo "module: $(modinfo -n asus_wmi)"
fi

INITRD=/var/lib/omarchy/boot/current/linux-omarchy/initramfs.img
if [ -r "$INITRD" ]; then
  if lsinitcpio "$INITRD" 2>/dev/null | grep -qE 'asus[-_]wmi|asus_wmi'; then
    echo "INITRAMFS_HAS_ASUS_WMI=yes"
    lsinitcpio "$INITRD" | grep -E 'asus[-_]wmi|asus_wmi' | head
  else
    echo "INITRAMFS_HAS_ASUS_WMI=no"
  fi
fi

systemctl is-active asus-fnlock-restore.service asus-fnlock-persist.service
