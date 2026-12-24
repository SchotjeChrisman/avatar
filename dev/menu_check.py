"""Drags the avatar and uses its menu with a real pointer."""

import json
import subprocess
import sys
import time
from pathlib import Path

from live_avatar import LiveAvatar

CHEST = (344, 520)
# Rows of the menu, from its lower edge at y 236 in the window.
QUIT, MUTE, HIDE, SIZES = 212, 175, 139, 102


def window_rect():
    tree = json.loads(subprocess.check_output(["swaymsg", "-t", "get_tree"]))
    floating = [window for output in tree["nodes"] for workspace in output["nodes"] for window in workspace["floating_nodes"]]
    rect = floating[0]["rect"]
    return rect["x"], rect["y"], rect["width"], rect["height"]


def open_menu(x, y):
    mark = len(avatar.log())
    avatar.point("move", x, y, "wait", 100, "rightclick")
    is_open = avatar.wait_for_log("menu opened", 6, mark)
    avatar.wait_for_fits(3)
    return is_open


def click(x, y):
    avatar.point("move", x, y, "wait", 300, "click")


avatar = LiveAvatar(sys.argv[1], ["--still"], draws_interface=True)
avatar.report(avatar.arrives(), "it starts")
time.sleep(1)

avatar.point("move", *CHEST, "wait", 200, "press", "wait", 200, "move", CHEST[0] + 4, CHEST[1], "wait", 300, "release")
time.sleep(1.5)
avatar.report(window_rect() == (100, 0, 500, 720), "an unsteady click does not move it")
steps = [step for x in range(10, 210, 10) for step in ("move", CHEST[0] + x, CHEST[1] + x // 4, "wait", 60)]
avatar.point("move", *CHEST, "wait", 200, "press", "wait", 200, *steps, "wait", 200, "release")
time.sleep(1)
x, y, width, height = window_rect()
avatar.report(x > 180 and y > 20 and (width, height) == (500, 720), f"it can be dragged (to {x}, {y})")

avatar.wait_for_fits(2)
avatar.report(open_menu(x + 244, y + 520), "a right click opens the menu")
avatar.picture("menu")
click(x + 300, y + SIZES)
time.sleep(2.5)
x, y, width, height = window_rect()
avatar.report((width, height) == (625, 900), f"Bigger makes it bigger ({width}x{height})")
avatar.picture("bigger")
avatar.wait_for_fits(2)

# Everything in the window is a quarter larger now. The menu is still open, and
# the first click closes it.
BELLY = (x + round(250 * 1.25), y + round(520 * 1.25))
click(*BELLY)
mark = len(avatar.log())
click(*BELLY)
avatar.report(avatar.wait_for_log("poked: belly", 3, mark), "a click finds the belly at another size")
avatar.report(open_menu(x + round(244 * 1.25), y + round(520 * 1.25)), "the menu opens again")
click(x + round(244 * 1.25), y + round(HIDE * 1.25))
avatar.report(avatar.is_hidden("hidden"), "Hide hides it")
code, text = avatar.command("show")
avatar.report(code == 6, f"no program can bring it back ({text!r})")
code, text = avatar.command("toggle")
avatar.report((code, text) == (0, "visible"), "the hide key can")
mark = len(avatar.log())
avatar.report(avatar.wait_for_log("sat down in its place", 25, mark), "and it comes back")
avatar.wait_for_fits(3)
muted = Path("/tmp/home/.local/share/godot/app_userdata/Avatar/is_muted")
for is_muted, name in (True, "Mute silences it, also the next time"), (False, "Unmute gives its voice back"):
    open_menu(x + 305, y + 650)
    avatar.picture(f"muted-{not is_muted}")
    click(x + round(244 * 1.25), y + round(MUTE * 1.25))
    time.sleep(1)
    avatar.report(muted.exists() == is_muted, name)
    click(*BELLY)
    time.sleep(1)
avatar.report(open_menu(x + 305, y + 650), "the menu opens again")
click(x + round(244 * 1.25), y + round(QUIT * 1.25))
try:
    code = avatar.process.wait(25)
except subprocess.TimeoutExpired:
    code = None
avatar.report(code == 0, f"Quit ends it (exit {code})")
errors = [line for line in avatar.log().splitlines() if "ERROR" in line]
avatar.report(not errors, f"no errors in the log {errors[:3]}")
sys.exit(1 if avatar.failures else 0)
