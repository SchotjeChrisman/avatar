# Avatar

A plush tiger that lives on the desktop, above every app, on Linux (Wayland) and macOS. Built with Godot 4.8.

**Status: early.** The transparent, click-through window works with a placeholder character. The real tiger, its animation and an `avatar` command for controlling it come next.

## Run

Linux, with Nix:

```sh
nix run github:SchotjeChrisman/avatar
```

macOS on Apple silicon: build `build/macos/Avatar.zip` as described under Development, unpack it and open the app. It has no Dock icon; `killall Avatar` stops it.

## Desktop setup

macOS needs nothing. A Wayland desktop decides itself which windows stay on top, so Hyprland needs one rule:

```lua
hl.window_rule({
  name = "avatar",
  match = { class = "^Avatar$" },
  float = true,
  pin = true,
  no_initial_focus = true,
  no_shadow = true,
  no_blur = true,
  border_size = 0,
  rounding = 0,
  move = { "monitor_w - window_w - 24", "monitor_h - window_h - 24" },
})
```

## Development

Everything runs in a container, without a GPU or a display.

```sh
podman build -t avatar-dev dev
dev/run.sh dev/check.sh            # type checks and unit tests
dev/run.sh dev/desktop_test.sh 1.5 # the real window on a headless desktop, at a screen scale
dev/run.sh dev/export.sh           # the Linux program and the Mac app, into build/
```

`dev/desktop_test.sh` puts the avatar over another app's window, clicks on and beside the tiger, and leaves its screenshots and logs in `build/`.
