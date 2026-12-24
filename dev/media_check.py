"""Plays music and a video, and checks that the avatar listens and watches."""

import os
import subprocess
import sys
import time
from pathlib import Path

from hyprland_stand_in import HyprlandStandIn
from live_avatar import LiveAvatar

SLEEP_AFTER_SECONDS = 8

played_sound = Path(sys.argv[1]) / "played_sound"


def play(what):
    played_sound.write_text(what)
    return len(avatar.log()) if "avatar" in globals() else 0


def notices(text, seconds, claim, after):
    avatar.report(avatar.wait_for_log(text, seconds, after), claim)


def recorders():
    return subprocess.run(["sh", "-c", "cat /proc/[0-9]*/cmdline | tr '\\0' '\\n' | grep -c pw-record$"], capture_output=True, text=True).stdout.strip()


def nose(name):
    """Where the pink nose is in a picture, from the left."""
    picture = avatar.picture(name)
    places = [
        index % picture.width
        for index, (red, green, blue) in enumerate(picture.getdata())
        if red > 190 and 90 < green < 170 and 70 < blue < 150 and red - green > 60
    ]
    return sum(places) / max(1, len(places))


play("silence")
hyprland = HyprlandStandIn()
hyprland.other_window_corner, hyprland.other_window_size = [1200, 100], [600, 400]
avatar = LiveAvatar(sys.argv[1], [f"--sleep-after={SLEEP_AFTER_SECONDS}"], environment={
    **hyprland.environment,
    "PATH": f"/work/dev:{os.environ['PATH']}",
    "PLAYED_SOUND": str(played_sound),
})
hyprland.avatar_pid = avatar.process.pid
avatar.report(avatar.arrives(), "it starts")
avatar.report("listening to music" not in avatar.log(), "in silence it just sits")

avatar.point("move", 1000, 100, "wait", 200, "move", 900, 150)
time.sleep(1)
last_touched = len(avatar.log())
mark = play("drums")
notices("listening to music: true", 6, "it listens to music", mark)
time.sleep(SLEEP_AFTER_SECONDS)
for number in range(4):
    avatar.picture(f"music-{number}")

mark = len(avatar.log())
hyprland.other_window_keeps_screen_on = True
notices("watching a video: true", 8, "it notices a video", mark)
notices("listening to music: false", 4, "and stops dancing", mark)
time.sleep(2)
to_the_right = nose("video-right")
hyprland.other_window_corner = [-900, 100]
time.sleep(3)
to_the_left = nose("video-left")
avatar.report(to_the_right - to_the_left > 60, f"its head follows the video window ({to_the_left:.0f} to {to_the_right:.0f})")

mark = play("silence")
time.sleep(SLEEP_AFTER_SECONDS)
avatar.report("watching a video: false" not in avatar.log()[mark:], "it keeps watching a silent video")
avatar.report("reaction: sleepy" not in avatar.log()[last_touched:], "music and video keep it awake")

mark = play("drums")
hyprland.other_window_keeps_screen_on = False
notices("watching a video: false", 8, "it looks away when the video is over", mark)
notices("listening to music: true", 6, "and listens to the music again", mark)

mark = play("silence")
notices("listening to music: false", 8, "it stops when the music does", mark)
notices("reaction: sleepy", 10, "and gets sleepy, left alone", mark)

mark = len(avatar.log())
avatar.command("hide")
notices("listening: false", 25, "hidden, it does not listen", mark)
avatar.report(recorders() == "0", f"and no recorder is left ({recorders()})")
avatar.finish()
