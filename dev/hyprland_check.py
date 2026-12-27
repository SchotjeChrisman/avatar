"""Checks what the avatar does on Hyprland, against a stand-in."""

import statistics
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


def places_after(command, then):
    """Where the window went after a command, until the log says it is over."""
    hyprland.orders = []
    mark = len(avatar.log())
    avatar.command(command)
    avatar.report(avatar.wait_for_log(then, 25, mark), f"{command}: {then}")
    time.sleep(2)
    return moves()


def moves():
    return [order[1:] for order in hyprland.orders if order[0] == "move"]


# Asked a frame after connecting, this would be 16 ms or more.
MOST_SECONDS_BLOCKED = 0.005
HOME, EDGE = (100, 0), (0, 0)
GONE, ARRIVED = "at most 10 frames a second", "sat down in its place"
avatar.report(avatar.arrives(), "it arrives")
way = moves()
avatar.report(way[0] == EDGE and way[-1] == HOME, "the first time it prances to where Hyprland put it")
way = places_after("toggle", GONE)
avatar.report(EDGE in way and len(way) > 2, f"hidden, the window goes to the edge of the screen in {len(way)} steps")
avatar.report(min(x for x, _ in way) == 0, "and never beyond it, where another screen may be")
avatar.report(way[-1] == HOME, "and the empty window waits in its place")
way = places_after("toggle", ARRIVED)
avatar.report(way[0] == EDGE and way[-1] == HOME, "it prances back to its place")
xs = [x for x, _ in way]
avatar.report(xs == sorted(xs), "without turning back")

hyprland.corner = [300, 60]
way = places_after("toggle", GONE)
avatar.report(way[-1] == (300, 60), f"dragged just before it is hidden, it keeps the new place ({way[-1]})")
mark = len(avatar.log())
avatar.command("toggle")
avatar.command("play", "nod")
avatar.report(avatar.wait_for_log("gesture: nod", 25, mark), "a gesture that is asked for on its way")
log = avatar.log()[mark:]
avatar.report(-1 < log.find("sat down") < log.find("gesture: nod"), "waits until it sits")
hyprland.corner = [100, 0]
time.sleep(3)

mark = len(avatar.log())
hyprland.other_window_fullscreen = 1
time.sleep(1.5)
avatar.report("at most 10 frames" not in avatar.log()[mark:], "a maximized app does not hide it")
avatar.report(avatar.catches_click(344, 520), "it catches a click")
hyprland.other_window_fullscreen = 2
avatar.report(avatar.is_hidden("fullscreen", mark), "a fullscreen app does")
frames_when_hidden = avatar.frames_drawn_when(10, mark)
avatar.report(not avatar.catches_click(344, 520), "and a click passes to that app")
code, text = avatar.command("play", "wave")
avatar.report(code == 6 and "fullscreen" in text, f"a gesture is refused then ({code}, {text!r})")
time.sleep(3)
mark = len(avatar.log())
hyprland.other_window_fullscreen = 0
avatar.report(avatar.wait_for_log(ARRIVED, 25, mark), "and it comes back afterwards")
avatar.wait_for_fits()
frames = avatar.frames_drawn_when(60, mark) - frames_when_hidden
avatar.report(len(avatar.picture("back").getcolors(1 << 24)) > 100, "and is on the screen")
avatar.report(avatar.catches_click(344, 520), "and catches clicks again")
avatar.report(frames < 12, f"hardly anything was drawn in the 5 seconds between ({frames} frames)")

code, text = avatar.command("look", "900", "100")
avatar.report(code == 0, f"it can look at a place ({text!r})")

hyprland.corner = [640, 300]
time.sleep(2)
hyprland.screens, hyprland.corner = [(0, 0, 1280, 1100)], [390, 190]
time.sleep(2)
hyprland.screens, hyprland.corner = [(0, 0, 1920, 1200)], [390, 190]
time.sleep(2)
avatar.report(hyprland.corner == [640, 300], f"moved by the system when the screen went and came, it goes back to its place ({hyprland.corner})")
avatar.process.terminate()
avatar.process.wait(10)
(avatar.output / "first-run.log").write_text(avatar.log())
hyprland.corner, hyprland.orders = [100, 0], []
avatar = start()
avatar.report(("move", 640, 300) in hyprland.orders and hyprland.corner == [640, 300], f"it goes back to where it was left ({hyprland.orders})")
avatar.process.terminate()
avatar.process.wait(10)

hyprland.corner = [100, 0]
hyprland.seconds_to_answer = 0.9
avatar = start()
avatar.report(avatar.arrives(), "it also comes on a slow desktop")
hyprland.seconds_to_answer = 0
time.sleep(4)
seen = avatar.picture("slow-desktop")
columns = [x for x in range(0, seen.width, 4) if any(max(seen.getpixel((x, y))) > 40 for y in range(0, seen.height, 8))]
avatar.report(columns and columns[0] < 130 and columns[-1] > 380, "and sits in the middle of its window")
avatar.process.terminate()
avatar.process.wait(10)

hyprland.other_window_fullscreen = 2
avatar = LiveAvatar(sys.argv[1], environment=hyprland.environment)
hyprland.avatar_pid = avatar.process.pid
avatar.report(avatar.is_hidden("started-under-fullscreen"), "started under a fullscreen app, it stays away")
avatar.report(not any(avatar.catches_click(*place) for place in [(344, 520), (130, 40), (580, 700)]), "and catches no clicks")
seconds_blocked = statistics.quantiles(hyprland.seconds_blocked, n=10)[-1]
avatar.report(seconds_blocked < MOST_SECONDS_BLOCKED, f"it does not make the desktop wait for its questions ({seconds_blocked * 1000:.1f} ms)")
hyprland.stop()
avatar.finish()
