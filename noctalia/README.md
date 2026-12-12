# Noctalia

Noctalia is a desktop shell for Wayland compositors. It provides a bar,
launcher, control center, notifications, and other desktop-shell features; it
is not itself a compositor.

Noctalia requires a compositor that exposes the layer-shell and workspace
protocols it uses. It does not support Mutter/GNOME: GNOME already provides its
own desktop shell, `gnome-shell`.

## Usage

After installing and activating this sysext, start Noctalia from a Wayland
session:

```sh
noctalia
```

For normal use, add `noctalia --daemon` to your compositor's autostart
configuration so that it is started once for each graphical session. Configure
shortcuts in the compositor as well. For example, these commands toggle common
Noctalia interfaces:

```sh
noctalia msg panel-toggle launcher
noctalia msg panel-toggle control-center
noctalia msg settings-toggle
```

Noctalia owns the desktop notification service and the status-notifier tray in
non-Plasma sessions. Disable any other notification daemon or tray host before
starting it to avoid conflicts.

See the [Noctalia documentation](https://docs.noctalia.dev/noctalia/) for
compositor-specific autostart and keybinding examples, configuration, and the
full IPC command reference.

## Supported compositors

Noctalia has native integrations for Umbriel, Niri, Hyprland, Sway, Scroll,
Labwc, and MangoWC. KDE Plasma, dwl, and other compatible Wayland compositors
can use Noctalia through the standard Wayland protocols.

## Compatibility

This sysext is compatible with Fedora Atomic Desktops when using a supported
Wayland compositor; it is not compatible with the default GNOME/Mutter session.
