# Avatar

A plush tiger that lives on the desktop, above every app, on Linux (Wayland) and macOS. Built with Godot 4.8.

**Status: early.** The transparent, click-through window works, and a plush tiger breathes, blinks, turns its head to the cursor, answers clicks and stroking, moves along with music, watches videos, and falls asleep when the computer is left alone. Programs can let it talk and ask questions with the `avatar` command.

## Run

Linux, with Nix:

```sh
nix run github:SchotjeChrisman/avatar              # try it
nix profile install github:SchotjeChrisman/avatar  # install it, with the avatar command
```

On NixOS, add `github:SchotjeChrisman/avatar` to the inputs of your flake and `avatar.packages.x86_64-linux.default` to `environment.systemPackages`.

macOS on Apple silicon: install it from this repository with [Git Market](https://github.com/SchotjeChrisman/git-market), which also updates it. Or download the zip of the [latest release](https://github.com/SchotjeChrisman/avatar/releases/latest), unpack it and move the app to Applications. It is not notarized by Apple, so the first time macOS refuses to open a downloaded copy until you allow it in System Settings, under Privacy & Security.

It has no Dock icon; its icon in the menu bar has Quit, and so has a right click on the avatar.

## The `avatar` command

Any program or AI system that can run a command can use the avatar. The Nix package puts it on your `PATH`. On macOS it is inside the app; link it once to a folder on your `PATH`, and it stays up to date with the app:

```sh
sudo mkdir -p /usr/local/bin
sudo ln -sf /Applications/Avatar.app/Contents/Helpers/avatar /usr/local/bin/avatar
```

```sh
avatar say "The build is green" --mood happy --from Builder
avatar ask "Deploy to production?" --option Deploy --option Wait --from Builder --timeout 2m
avatar play celebrate
```

`avatar --help` explains everything an AI needs, `avatar list` names every mood and gesture. `ask` prints the option that was clicked; exit codes tell a timeout from a dismissed question. With `--json` every answer is one line of JSON.

To tell an AI about it, a line such as this in its instructions is enough: *You can talk to me through the character on my desktop with the `avatar` command. Run `avatar --help` first.*

Messages from several programs wait for their turn. They are shown as plain text and never run or opened. The app listens on a socket in a folder that only your user can open, and on no network port; from another machine, run the command over SSH.

`avatar toggle` hides or shows the avatar for you. Once you have hidden the avatar, no program can bring it back. On macOS the keys are Control-Option-A; on Hyprland, bind the command to a key as shown below.

Known limits: the hide key works within 2 seconds while up to 100 programs keep the avatar busy with ordinary text. With hundreds of programs, or text jumbled from many scripts, it can take longer and messages can fail with "the avatar does not answer".

## Daily use

Drag the avatar to move it. A right click opens a menu to make it smaller or bigger, hide it, mute its voice, quit, and on macOS to start it at login. On macOS a tiger icon in the menu bar has the same options, and brings a hidden avatar back. It remembers its size, and on macOS and Hyprland also its place. While a fullscreen app is in front on its screen it goes away, and messages wait until afterwards. It prances off the nearest edge of its screen when it goes, in about four seconds from a corner, and back to its place when it comes. On a Wayland desktop other than Hyprland a window cannot move itself, so there it does so at the edge of its own window.

### Voice

The tiger reads its messages aloud, in English or Dutch: the language given with `--lang en` or `--lang nl`, or else the one the text looks like. The voice is made by a computer, on your own computer: no text leaves it. Mute in the menu silences it, also the next time it starts, and on macOS it stays silent while an app is in a call. A message stays on screen until it has been read. On Linux it needs `pw-play` of PipeWire.

The voice is that of a boy who does not exist: [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS) made him up from a description, and [Chatterbox](https://github.com/resemble-ai/chatterbox) speaks with his voice, through [ONNX Runtime](https://onnxruntime.ai). The licenses of the last two are in `voice/licenses`. The voice takes about 750 MB of disk, and several hundred MB of memory only while it makes a sentence, which starts a few seconds after the message appears. On macOS it needs version 14 or newer.

### Music and video

While music plays the tiger taps its foot on the beat and nods on every other one. While a video plays it mostly looks at that window, at the cursor when that comes close, and at you now and then.

For the beat it listens to what the computer plays, not to the microphone. Every hundredth of a second only the loudness is kept, for six seconds; no sound is stored or sent. It listens only while the tiger is on screen, and on macOS only while an app plays something and no app is in a call. macOS 14.2 or newer asks for permission; without it the tiger sways without the beat. Older versions of macOS have music only without the beat, or not at all. Linux needs `pw-record` of PipeWire 1.4 or newer.

A video is noticed, also a muted one, when its app keeps the screen on for it. On macOS the app must have its sound output open. On Linux only Hyprland tells that, and only for apps that ask the Wayland way.

## Desktop setup

macOS needs nothing. A Wayland desktop decides itself which windows stay on top, so Hyprland needs a rule, and it is the place for the hide key and for starting at login:

```lua
hl.bind("SUPER + A", hl.dsp.exec_cmd("avatar toggle"))
hl.on("hyprland.start", function() hl.exec_cmd("avatar-app") end)

hl.window_rule({
  name = "avatar",
  match = { class = "^Avatar$" },
  float = true,
  pin = true,
  no_initial_focus = true,
  no_shadow = true,
  no_blur = true,
  no_anim = true,
  border_size = 0,
  rounding = 0,
  move = { "monitor_w - window_w - 24", "monitor_h - window_h - 24" },
})
```

Without `no_anim`, Hyprland's own animation trails behind the prance.

On macOS and Hyprland the avatar sees the cursor anywhere on the screen. Other Wayland desktops only tell where it is while it is over the avatar, and not when an app is fullscreen. Falling asleep needs a desktop with `ext-idle-notify`, such as Hyprland or Sway.

## Development

Everything runs in a container, without a GPU or a display.

```sh
podman build -t avatar-dev dev
voice/fetch.sh                     # downloads the voice, 700 MB, for export.sh and the voice check
dev/run.sh dev/check.sh            # type checks and unit tests
dev/run.sh dev/desktop_test.sh 1.5 # the real window on a headless desktop, at a screen scale
dev/run.sh dev/live_check.sh movement   # it moves, and looks at a cursor outside its window
dev/run.sh dev/live_check.sh media      # music and video, with stand-ins
dev/run.sh dev/live_check.sh voice      # reading aloud with the real voice
dev/run.sh dev/live_check.sh reactions  # clicks, strokes, falling asleep and waking
dev/run.sh dev/live_check.sh command    # the avatar command: bubbles, questions, hiding
dev/run.sh dev/live_check.sh menu       # dragging, resizing, hiding and quitting
dev/run.sh dev/live_check.sh hyprland   # fullscreen apps and remembering its place
dev/run.sh dev/film.sh             # contact sheets of every mood and gesture, into build/film/
dev/run.sh dev/look.sh             # the tiger from a few sides and close up, into build/look/
dev/run.sh dev/icon.sh             # the app's icon, after a change to the tiger's face
dev/run.sh dev/export.sh           # the Linux program and the Mac app, into build/
```

Without a graphics card the full fur takes seconds to draw, so the checks start the app with `-- --thin-fur`. With `-- --measure` it writes down how long the graphics card works on a frame.

GitHub runs the checks, builds the Nix package and starts the Mac app on a real Mac for every push. To release, raise `config/version` in `project.godot`, commit, and push a tag with that version, such as `v0.1.0`.

`dev/desktop_test.sh` puts the avatar over another app's window, clicks on and beside the tiger, and leaves its screenshots and logs in `build/`.
