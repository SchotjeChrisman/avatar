"""Lets the avatar read texts aloud with its real voice."""

import os
import subprocess
import sys
import time
import wave
from pathlib import Path

from live_avatar import LiveAvatar

played = Path(sys.argv[1]) / "played"
recordings = Path("/tmp/home/.local/share/godot/app_userdata/Avatar/speech")


def programs(name):
    lines = subprocess.run(["sh", "-c", "cat /proc/[0-9]*/cmdline | tr '\\0' '\\n'"], capture_output=True, text=True).stdout.splitlines()
    return sum(line.endswith(name) for line in lines)


def seconds_played():
    total = 0.0
    for path in played.glob("*.wav"):
        with wave.open(str(path)) as recording:
            total += recording.getnframes() / recording.getframerate()
    return total


played.mkdir(exist_ok=True)
for old in played.iterdir():
    old.unlink()
# Where this runs the voice can take minutes, and a tiger that sleeps keeps its messages.
avatar = LiveAvatar(sys.argv[1], ["--sleep-after=3600"], environment={"PATH": f"/work/dev:{os.environ['PATH']}", "PLAYED_FOLDER": str(played)}, draws_interface=True)
avatar.report(avatar.arrives(), "it starts")

mark = len(avatar.log())
avatar.command("say", "The build is finished, and every test has passed. You have earned a quiet evening.", "--for", "1s")
avatar.report(avatar.wait_for_log("reading aloud", 200, mark), "it reads a message aloud")
avatar.report("language en" in avatar.log()[mark:], "in English")
avatar.report(avatar.wait_for_log("listening: false", 3, mark), "it does not listen to itself")
avatar.report("bubble: none" not in avatar.log()[mark:], "the message stays while it reads")
avatar.report(avatar.wait_for_log("read to the end", 220, mark), "it reads to the end")
avatar.report(avatar.wait_for_log("bubble: none", 5, mark), "and then the message goes away")
avatar.report(len(list(played.iterdir())) == 2 and 3 < seconds_played() < 15, f"in two parts, {seconds_played():.1f} s together")
avatar.report(not list(recordings.iterdir()), "no recording is left")

mark = len(avatar.log())
avatar.command("say", "--lang", "nl", "--", "--help is ready.")
avatar.report(avatar.wait_for_log("reading aloud", 200, mark), "it reads a text that looks like an option")
avatar.report("language nl" in avatar.log()[mark:], "in Dutch")
avatar.command("clear")
time.sleep(1)
avatar.report(programs("pw-play") == 0 and programs("speak") == 0, "it stops at once when the message is taken away")
avatar.report(not list(recordings.iterdir()), "and leaves nothing behind")

(played / "hang").touch()
mark = len(avatar.log())
avatar.command("say", "Is anybody there?", "--for", "1s")
avatar.report(avatar.wait_for_log("bubble: none", 220, mark), "a player that hangs does not keep the message")
time.sleep(1)
avatar.report(programs("pw-play") == 0, "and is stopped")
avatar.finish()
