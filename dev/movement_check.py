"""Runs the avatar with a stand-in for Hyprland that moves the cursor."""

import statistics
import sys
import time

from PIL import ImageChops

from hyprland_stand_in import HyprlandStandIn
from live_avatar import LiveAvatar

LEAST_NOSE_TRAVEL = 60

def changed_pixels(first, second):
    difference = ImageChops.difference(first, second).convert("L")
    return sum(difference.histogram()[25:])


def nose_position(picture):
    """The middle of the nose, in pixels from the window's left edge."""
    pixels = picture.load()
    pink = [
        x
        for x in range(picture.width)
        for y in range(picture.height)
        if pixels[x, y][0] > 225 and pixels[x, y][1] < 0.75 * pixels[x, y][0] and pixels[x, y][2] < 0.65 * pixels[x, y][0]
    ]
    # A few bright hairs are as pink as the nose, so not the average.
    return statistics.median(pink)


def look_at(place, name):
    # Wiggling keeps the cursor interesting while the head turns.
    for step in range(12):
        hyprland.cursor = [place[0] + step % 2 * 3, place[1]]
        time.sleep(0.25)
    return avatar.picture(name)


hyprland = HyprlandStandIn()
avatar = LiveAvatar(sys.argv[1], environment=hyprland.environment)
hyprland.avatar_pid = avatar.process.pid
avatar.report(avatar.arrives(), "it starts")
time.sleep(2)

first = avatar.picture("idle-1")
time.sleep(1.3)
moved = changed_pixels(first, avatar.picture("idle-2"))
avatar.report(moved > 300, f"it moves by itself ({moved} pixels changed)")
left = nose_position(look_at((-900, 300), "looks-left"))
right = nose_position(look_at((1500, 300), "looks-right"))
avatar.report(right - left > LEAST_NOSE_TRAVEL, f"its head follows the cursor outside the window (nose from {left:.0f} to {right:.0f})")
avatar.report(hyprland.heard == {"cursorpos", "j/clients", "j/monitors"}, f"it asked Hyprland for {sorted(hyprland.heard)}")
fits = avatar.log().count("click area fitted")
avatar.report(fits > 10, f"the click area was fitted {fits} times")
avatar.report("noticed the cursor" not in avatar.log(), "a cursor far away is not greeted")
hyprland.cursor = [330, 500]
avatar.report(avatar.wait_for_log("noticed the cursor", 5), "a cursor that comes near is")
for rate in (60, 30):
    avatar.report(f"at most {rate} frames a second" in avatar.log(), f"it asks for {rate} frames a second when it should")
hyprland.stop()
avatar.finish()
