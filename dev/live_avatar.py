"""Helpers for the checks that watch a running avatar on the headless desktop."""

import os
import re
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image

SCREEN = "1200x900"
COMMAND = "/work/client/bin/linux/avatar"
# Where sway puts the window, see headless_desktop.sh.
WINDOW = (100, 0, 600, 720)


class LiveAvatar:
    # Of every avatar a check starts, so none is forgotten at the end.
    failures = []

    def __init__(self, output, arguments=(), environment=None, draws_interface=False):
        self.output = Path(output)
        # Mesa's driver crashes when Godot draws a bubble, the other one is slower.
        mesa = next(Path("/usr/share/vulkan/icd.d").glob("lvp_icd*.json"))
        driver = os.environ["VK_DRIVER_FILES"] if draws_interface else mesa
        log = open(self.output / "avatar.log", "w")
        self.process = subprocess.Popen(
            ["godot", "--path", "/work", "--verbose", "--rendering-method", "mobile", "--", "--thin-fur", *arguments],
            env={**os.environ, "VK_DRIVER_FILES": str(driver), **(environment or {})},
            stdout=log,
            stderr=log,
        )

    def log(self):
        return (self.output / "avatar.log").read_text()

    def wait_for_log(self, text, seconds, after=0):
        deadline = time.time() + seconds
        while time.time() < deadline:
            if text in self.log()[after:]:
                return True
            time.sleep(0.1)
        return False

    def report(self, is_ok, claim):
        print(("ok    " if is_ok else "FAIL  ") + claim, flush=True)
        if not is_ok:
            self.failures.append(claim)

    def picture(self, name):
        path = self.output / f"{name}.png"
        subprocess.run(["grim", str(path)], check=True)
        return Image.open(path).convert("RGB").crop(WINDOW)

    def point(self, *steps):
        subprocess.run(["/tmp/vpointer", SCREEN, *map(str, steps)], check=True)

    def frames_drawn_when(self, frame_rate, after):
        """As of the first change to that frame rate from then on."""
        return int(re.search(rf"at most {frame_rate} frames a second, (\d+) drawn so far", self.log()[after:])[1])

    def is_hidden(self, name, after=0):
        """Whether it is gone from the screen, also when looked at again later."""
        self.wait_for_log("at most 10 frames a second", 25, after)
        time.sleep(2)
        colors = self.picture(name).getcolors()
        return colors is not None and len(colors) == 1

    def arrives(self):
        """Whether it has sat down in its place, and clicks reach it there."""
        has_arrived = self.wait_for_log("sat down in its place", 40)
        self.wait_for_fits()
        return has_arrived

    def wait_for_fits(self, count=3):
        """The click area follows what was drawn, a few frames later on this slow driver."""
        for _ in range(count):
            self.wait_for_log("click area fitted", 4, len(self.log()))

    def catches_click(self, x, y):
        mark = len(self.log())
        self.point("move", x, y, "wait", 200, "click")
        return self.wait_for_log("clicked at", 2, mark)

    def command(self, *arguments):
        """Runs the real `avatar` command; returns its exit code and what it printed."""
        result = subprocess.run([COMMAND, *arguments], capture_output=True, text=True, timeout=60)
        return result.returncode, (result.stdout + result.stderr).strip()

    def finish(self):
        errors = [line for line in self.log().splitlines() if "ERROR" in line]
        self.report(not errors, f"no errors in the log {errors[:3]}")
        self.report(self.process.poll() is None, "it is still running")
        self.process.terminate()
        sys.exit(1 if self.failures else 0)
