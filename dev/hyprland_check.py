"""Checks what the avatar does on Hyprland, against a stand-in."""

import sys
import time

from hyprland_stand_in import HyprlandStandIn
from live_avatar import LiveAvatar


def start():
    started = LiveAvatar(sys.argv[1], environment=hyprland.environment)
    hyprland.avatar_pid = started.process.pid
    started.report(started.wait_for_log("click area fitted", 40), "it starts")
    time.sleep(2)
    return started


hyprland = HyprlandStandIn()
avatar = start()
avatar.report(not [order for order in hyprland.orders if order[0] == "move"], "the first time it stays where Hyprland put it")

hyprland.other_window_fullscreen = 1
time.sleep(1.5)
avatar.report("at most 10 frames" not in avatar.log(), "a maximized app does not hide it")
avatar.report(avatar.catches_click(344, 520), "it catches a click")
hyprland.other_window_fullscreen = 2
avatar.report(avatar.is_hidden("fullscreen"), "a fullscreen app does")
frames_when_hidden = avatar.frames_drawn()
avatar.report(not avatar.catches_click(344, 520), "and a click passes to that app")
code, text = avatar.command("play", "wave")
avatar.report(code == 6 and "fullscreen" in text, f"a gesture is refused then ({code}, {text!r})")
time.sleep(3)
mark = len(avatar.log())
hyprland.other_window_fullscreen = 0
avatar.report(avatar.wait_for_log("click area fitted", 5, mark), "and it comes back afterwards")
frames = avatar.frames_drawn() - frames_when_hidden
avatar.report(len(avatar.picture("back").getcolors(1 << 24)) > 100, "and is on the screen")
avatar.report(avatar.catches_click(344, 520), "and catches clicks again")
avatar.report(frames < 12, f"hardly anything was drawn in the 5 seconds between ({frames} frames)")

code, text = avatar.command("look", "900", "100")
avatar.report(code == 0, f"it can look at a place ({text!r})")

hyprland.corner = [640, 300]
time.sleep(2)
avatar.process.terminate()
avatar.process.wait(10)
(avatar.output / "first-run.log").write_text(avatar.log())
hyprland.corner, hyprland.orders = [100, 0], []
avatar = start()
avatar.report(("move", 640, 300) in hyprland.orders, f"it goes back to where it was left ({hyprland.orders})")
avatar.process.terminate()
avatar.process.wait(10)

hyprland.other_window_fullscreen = 2
avatar = LiveAvatar(sys.argv[1], environment=hyprland.environment)
hyprland.avatar_pid = avatar.process.pid
avatar.report(avatar.is_hidden("started-under-fullscreen"), "started under a fullscreen app, it stays away")
avatar.report(not any(avatar.catches_click(*place) for place in [(344, 520), (130, 40), (580, 700)]), "and catches no clicks")
hyprland.stop()
avatar.finish()
