"""Clicks and looks at the headless desktop; exits with 1 when a check fails."""

import json
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image

BACKDROP_COLOR = (33, 115, 140)
COLOR_TOLERANCE = 6
AVATAR_SIZE = (420, 520)
CLICK_COLUMNS, CLICK_ROWS = 9, 11
# The click area is fitted in steps of 4 logical pixels, so places this close to
# the tiger's edge may go either way.
EDGE_MARGIN = 6

output = Path(sys.argv[1])
failures = []


def report(is_ok, claim):
    print(("ok    " if is_ok else "FAIL  ") + claim)
    if not is_ok:
        failures.append(claim)


def windows(node):
    if node.get("app_id"):
        yield node
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from windows(child)


def is_backdrop(pixel):
    return all(abs(a - b) <= COLOR_TOLERANCE for a, b in zip(pixel, BACKDROP_COLOR))


def take_picture(name):
    subprocess.run(["grim", str(output / name)], check=True)
    return Image.open(output / name).convert("RGB")


def avatar_place():
    """The avatar's rectangle in logical pixels, and the screen's scale."""
    tree = json.loads(subprocess.check_output(["swaymsg", "-t", "get_tree"]))
    found = {window["app_id"]: window["rect"] for window in windows(tree)}
    report(set(found) == {"Avatar", "Backdrop"}, "both windows are open")
    if failures:
        sys.exit(1)
    return found["Avatar"], tree["nodes"][-1]["rect"]["width"]


def click_all(places, screen):
    """Clicks every place; returns how many clicks (the avatar, the app below) got."""
    before = click_counts()
    steps = [step for x, y in places for step in ("move", str(x), str(y), "wait", "30", "click")]
    subprocess.run(["/tmp/vpointer", f"{screen.width}x{screen.height}", *steps], check=True)
    time.sleep(1.5)
    after = click_counts()
    return after[0] - before[0], after[1] - before[1]


def click_counts():
    return (
        (output / "avatar.log").read_text().count("clicked at"),
        (output / "backdrop.log").read_text().count("backdrop clicked"),
    )


def places_on_and_beside_the_tiger(screen, rect, scale):
    on, beside = [], []
    margin = round(EDGE_MARGIN * scale)
    for row in range(CLICK_ROWS):
        for column in range(CLICK_COLUMNS):
            x = round((rect["x"] + rect["width"] * (column + 0.5) / CLICK_COLUMNS) * scale)
            y = round((rect["y"] + rect["height"] * (row + 0.5) / CLICK_ROWS) * scale)
            around = [(x + dx, y + dy) for dx in (-margin, 0, margin) for dy in (-margin, 0, margin)]
            shows_backdrop = {is_backdrop(screen.getpixel(place)) for place in around}
            if shows_backdrop == {True}:
                beside.append((x, y))
            elif shows_backdrop == {False}:
                on.append((x, y))
    return on, beside


def check_window(moment):
    screen = take_picture(f"{moment}.png")
    rect, logical_width = avatar_place()
    scale = screen.width / logical_width
    print(f"--    {moment}: screen scale {scale}, avatar at {rect}")
    report((rect["width"], rect["height"]) == AVATAR_SIZE, f"the avatar is {AVATAR_SIZE}")
    on, beside = places_on_and_beside_the_tiger(screen, rect, scale)
    report(len(on) > 15 and len(beside) > 15, f"the tiger is drawn over the app below, without a box ({len(on)} places on, {len(beside)} beside)")
    got = click_all(on, screen)
    report(got == (len(on), 0), f"{len(on)} clicks on the tiger reach (avatar, app below) = {got}")
    got = click_all(beside, screen)
    report(got == (0, len(beside)), f"{len(beside)} clicks beside the tiger reach (avatar, app below) = {got}")
    return scale


def check_startup():
    pictures = [Image.open(path).convert("RGB") for path in output.glob("startup-*.png")]
    rect, logical_width = avatar_place()
    scale = pictures[0].width / logical_width
    corner = round((rect["x"] + 8) * scale), round((rect["y"] + 8) * scale)
    report(all(is_backdrop(picture.getpixel(corner)) for picture in pictures), f"no box shows while the avatar starts ({len(pictures)} pictures)")


check_startup()
scale = check_window("started")
subprocess.run(["swaymsg", "output", "HEADLESS-1", "scale", str(scale * 1.25)], check=True, stdout=subprocess.DEVNULL)
time.sleep(4)
check_window("rescaled")
sys.exit(1 if failures else 0)
