# Auto clicker

A bar widget and background service that repeat mouse clicks on Omarchy.

Left click the bar item to open the controls. Right click it, or press Super+Alt+C, to start and stop. The panel chooses the mouse button, single / double / hold, the pause between clicks, a repeat count, a little random extra delay, and whether to click under the pointer or at a captured point.

Clicks go through `ydotool`. The plugin does not install that by itself.

## Install

```sh
omarchy plugin add https://github.com/htbzthtdht-byte/omarchy-autoclicker.git --enable
```

## Set up clicking

`ydotoold` has to be running and able to open `/dev/uinput`. Open the panel and choose **Set up ydotool**, or run:

```sh
bash ~/.config/omarchy/plugins/io.github.htbzthtdht-byte.autoclicker/setup.sh
```

The script asks for your password, installs the `ydotool` package if it is missing, and starts a root `ydotoold` whose socket is private to your user at `$XDG_RUNTIME_DIR/.ydotool_socket`. It writes `/etc/systemd/system/omarchy-autoclicker-ydotoold.service`. It does not change sudoers.

## Usage

- Left click the **Click** bar item to open or close the panel. Escape closes it.
- Right click the bar item, or press Super+Alt+C, to start or stop.
- Super+Alt+Shift+C opens the panel.
- Pause, repeat, jitter, and hold values are saved on the bar widget.
- Repeat `0` keeps going until you stop it.
- Fixed point captures the current pointer with `hyprctl cursorpos` and returns there before each click.

Add the hotkeys in `~/.config/hypr/bindings.lua` if they are not there yet:

```lua
o.bind("SUPER + ALT + C", "Toggle auto clicker", "omarchy-shell io.github.htbzthtdht-byte.autoclicker toggle")
o.bind("SUPER + ALT + SHIFT + C", "Open auto clicker", "omarchy-shell shell summon io.github.htbzthtdht-byte.autoclicker '{}'")
```

Shell commands:

```sh
omarchy-shell io.github.htbzthtdht-byte.autoclicker toggle
omarchy-shell io.github.htbzthtdht-byte.autoclicker status
omarchy-shell shell summon io.github.htbzthtdht-byte.autoclicker '{}'
```

Move the pointer off the bar before you start. Clicks land wherever the pointer is, including on the bar item.

## Dependencies

- `ydotool` (package) and `ydotoold` (daemon), installed by `setup.sh`
- `hyprctl`, used only to read the pointer position when you capture a fixed point

## Remove

```sh
omarchy plugin remove io.github.htbzthtdht-byte.autoclicker
sudo systemctl disable --now omarchy-autoclicker-ydotoold.service
sudo rm -f /etc/systemd/system/omarchy-autoclicker-ydotoold.service
sudo systemctl daemon-reload
```

Remove the two `o.bind` lines from `~/.config/hypr/bindings.lua` if you added them.
