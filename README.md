# ASUS FnLock Persist

Persist the ASUS Fn lock (`Fn+Esc` top-row behavior) state across reboots on
Arch Linux / Omarchy systems with an ASUS laptop.

The Linux `asus-wmi` driver exposes the current Fn lock state at
`/sys/devices/platform/asus-nb-wmi/fnlock`, but does not remember it across
reboots. This project saves changes while the system is running and restores
the saved value at boot.

## Contents

- `module/` — patched `asus-wmi` kernel module source (`asus-wmi.c`,
  `asus-wmi.h`, `Makefile`), kept in sync with the current `linux-omarchy`
  kernel plus the Fn lock sysfs attribute patch.
- `scripts/`
  - `asus-fnlock-save` — save the current sysfs value.
  - `asus-fnlock-restore` — restore the saved value at boot.
  - `asus-fnlock-watch` — watch sysfs for Fn+Esc changes and save them.
  - `build-module.sh` — build and install the patched module for a kernel.
  - `rebuild-all.sh` — rebuild for all installed kernels.
  - `install.sh` — install files, systemd units, and the pacman hook.
  - `verify.sh` — quick interactive check of save/restore behavior.
- `systemd/` — systemd services and a pacman hook that rebuilds the module
  after `linux-omarchy` upgrades.

## Installation

Run as root:

```bash
sudo ./scripts/install.sh
```

The installer copies the module source and scripts to `/usr/local`, installs
the systemd services and pacman hook, builds the module for the running
kernel, and enables the services. If Omarchy's boot image helper is available,
it also rebuilds the boot images so the patched module is included in the
initramfs.

The saved state lives in `/var/lib/asus-fnlock/state`.

## Notes

- Requires kernel headers for the running kernel (`/usr/lib/modules/$(uname -r)/build`).
- If a kernel update breaks the out-of-tree module, `asus-fnlock-restore`
  waits at most 2 seconds and then skips restoring Fn lock instead of delaying
  login. Check the build with
  `sudo /usr/local/bin/asus-fnlock-build-module "$(uname -r)"` and pacman's
  hook output in `/var/log/pacman.log`.
- `verify.sh` writes to the sysfs attribute and restarts services; review it
  before running.
- The module source is based on the Linux kernel `asus-wmi` driver from stable
  v7.3.10 with the Omarchy platform patches applied.

## License

The kernel module source is licensed under GPL-2.0-or-later; see
[LICENSE](LICENSE). Scripts and service files are provided under the same
terms unless noted otherwise.
