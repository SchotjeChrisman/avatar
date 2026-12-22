"""Clicks and looks at the headless desktop; exits with 1 when a check fails."""

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

BACKDROP_COLOR = (33, 115, 140)
COLOR_TOLERANCE = 6
AVATAR_SIZE = (420, 520)

output = Path(sys.argv[1])
failures = []


def report(is_ok, claim):
    print(("ok    " if is_ok else "FAIL  ") + claim)
    if not is_ok:
        failures.append(claim)


def windows(node):
    if node.get("app_id") or node.get("pid"):
        yield node
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from windows(child)


def is_backdrop(pixel):
    return all(abs(a - b) <= COLOR_TOLERANCE for a, b in zip(pixel, BACKDROP_COLOR))


def click(x, y):
    size = f"{screen.width}x{screen.height}"
    subprocess.run(["/tmp/vpointer", size, "move", str(x), str(y), "wait", "500", "click", "wait", "1000"], check=True)


def clicks(log_name, text):
    return (output / log_name).read_text().count(text)


screen = Image.open(output / "screen.png").convert("RGB")
tree = json.loads((output / "tree.json").read_text())
found = {window["app_id"]: window for window in windows(tree)}
print("windows:", {name: window["rect"] for name, window in found.items()})
report("Avatar" in found and "Backdrop" in found, "both windows are open")
if failures:
    sys.exit(1)
rect = found["Avatar"]["rect"]
report((rect["width"], rect["height"]) == AVATAR_SIZE, f"the avatar is {AVATAR_SIZE} at this screen scale")

scale = screen.width / tree["nodes"][-1]["rect"]["width"]
left, top = rect["x"] * scale, rect["y"] * scale
width, height = rect["width"] * scale, rect["height"] * scale
corner = (int(left + width * 0.04), int(top + height * 0.04))
body = (int(left + width * 0.47), int(top + height * 0.6))

report(is_backdrop(screen.getpixel(corner)), "the window corner shows the app below")
report(not is_backdrop(screen.getpixel(body)), "the tiger is drawn over the app below")

for name, place, expected in [("corner", corner, (0, 1)), ("tiger", body, (1, 0))]:
    before = clicks("avatar.log", "clicked at"), clicks("backdrop.log", "backdrop clicked")
    click(*place)
    after = clicks("avatar.log", "clicked at"), clicks("backdrop.log", "backdrop clicked")
    got = after[0] - before[0], after[1] - before[1]
    report(got == expected, f"a click on the {name} reaches (avatar, app below) = {got}, expected {expected}")

subprocess.run(["grim", str(output / "after-clicks.png")], check=True)
later = Image.open(output / "after-clicks.png").convert("RGB")
report(not is_backdrop(later.getpixel(body)), "the tiger stays on top after the app below is clicked")
sys.exit(1 if failures else 0)
