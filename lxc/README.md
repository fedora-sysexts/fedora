# lxc

[LXC](https://linuxcontainers.org/lxc/) (Linux Containers): userspace interface
for the Linux kernel containment features (`lxc`, `lxc-templates`, and `lxcfs`).

## How to use

- Install the sysext
- Create the runtime directories and default configuration files in `/etc` and
  `/var`:
  ```
  $ sudo systemd-tmpfiles --create /usr/lib/tmpfiles.d/lxc.conf
  ```
- Optional: Enable `lxcfs` and/or `lxc-net` if needed:
  ```
  $ sudo systemctl daemon-reload
  $ sudo systemctl enable --now lxcfs.service
  $ sudo systemctl enable --now lxc-net.service
  ```

## Compatibility

This sysext should be compatible with all Fedora variants (CoreOS, Atomic
Desktops, etc.).
