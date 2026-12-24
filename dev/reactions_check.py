"""Clicks and strokes the avatar with a real pointer, then leaves it alone."""

import sys
import time

from live_avatar import LiveAvatar

CHEST = (300, 520)
SPOTS = {"head": (350, 330), "belly": (350, 510), "right foot": (475, 675)}
# Longer than it takes to come in, or it is drowsy before the first click.
SLEEP_AFTER_SECONDS = 9


def reacts_with(mood, seconds, claim, after):
    avatar.report(avatar.wait_for_log(f"reaction: {mood}", seconds, after), claim)


avatar = LiveAvatar(sys.argv[1], [f"--sleep-after={SLEEP_AFTER_SECONDS}"])
avatar.report(avatar.arrives(), "it starts")

for spot, place in SPOTS.items():
    mark = len(avatar.log())
    avatar.point("move", *place, "wait", 200, "click")
    avatar.report(avatar.wait_for_log(f"poked: {spot}", 3, mark), f"a click there pokes the {spot}")

mark = len(avatar.log())
avatar.point("move", *CHEST, "wait", 200, *(["click", "wait", 150] * 5))
reacts_with("grumpy", 5, "five quick clicks make it grumpy", mark)
avatar.picture("grumpy")

mark = len(avatar.log())
# Short waits, so the strokes continue until it has got over the clicks.
strokes = [step for turn in range(110) for step in ("move", CHEST[0] + (35 if turn % 2 else -35), CHEST[1], "wait", 60)]
avatar.point(*strokes)
reacts_with("cozy", 1, "stroking it is enjoyed", mark)
avatar.picture("cozy")

mark = len(avatar.log())
reacts_with("sleepy", SLEEP_AFTER_SECONDS + 8, "left alone it gets sleepy", mark)
reacts_with("asleep", 25, "then falls asleep", mark)
time.sleep(4)
avatar.picture("asleep")

mark = len(avatar.log())
avatar.point("move", 1000, 100, "wait", 200, "move", 900, 150)
reacts_with("none", 5, "and wakes when the pointer moves", mark)
time.sleep(1.2)
avatar.picture("wakes")
avatar.finish()
