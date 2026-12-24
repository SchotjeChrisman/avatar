"""Uses the real `avatar` command on a running avatar, and clicks its answers."""

import json
import os
import socket
import stat
import subprocess
import sys
import threading
import time
from pathlib import Path

from live_avatar import LiveAvatar

COMMAND = "/work/client/bin/linux/avatar"
SOCKET = Path(os.environ["XDG_RUNTIME_DIR"]) / "avatar" / "avatar.sock"
PAPER = (255, 253, 248)
BUBBLE_BOTTOM = 236
BUTTON = (241, 231, 217)
LONGEST_TEXT = "The deployment has finished, but two of the forty checks took longer than they did yesterday. " * 4
TIGER_LEFT, TIGER_RIGHT = 88, 434


def run(*arguments):
    started = time.time()
    result = subprocess.run([COMMAND, *arguments], capture_output=True, text=True, timeout=60)
    result.seconds = time.time() - started
    return result


def start(*arguments):
    return subprocess.Popen([COMMAND, *arguments], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)


def expect(claim, result, code, text=""):
    printed = result.stdout + result.stderr
    avatar.report(result.returncode == code and text in printed, f"{claim} (exit {result.returncode}, {printed.strip()[:90]!r})")


def shows(text, seconds=6, after=0):
    return avatar.wait_for_log(f"bubble: {text}", seconds, after)


def is_ready(after=0):
    """Waits until the bubble has faded in and can be clicked."""
    is_clickable = avatar.wait_for_log("bubble can be clicked", 8, after)
    avatar.wait_for_fits()
    return is_clickable


def places_of(color, picture):
    pixels = picture.load()
    return [
        (x, y)
        for y in range(0, picture.height, 2)
        for x in range(0, picture.width, 2)
        if all(abs(a - b) <= 2 for a, b in zip(pixels[x, y], color))
    ]


def click_button(which, name, after):
    """Clicks the first or last button of the question on screen."""
    is_ready(after)
    # Some of the fur has the same color.
    places = [place for place in places_of(BUTTON, avatar.picture(name)) if place[1] < BUBBLE_BOTTOM]
    # One row of buttons: the leftmost and rightmost pixels belong to the outer two.
    x, y = (min if which == "first" else max)(places)
    offset = 6 if which == "first" else -6
    avatar.point("move", 100 + x + offset, y, "wait", 100, "click")


help_result, missing, missing_as_json = run("--help"), run("status"), run("status", "--json")
avatar = LiveAvatar(sys.argv[1], draws_interface=True)
expect("help works without the app", help_result, 0, "Exit codes")
expect("without the app it says so", missing, 3, "not running")
expect("also as JSON", missing_as_json, 3, json.dumps({"ok": False, "code": 3}, separators=(",", ":"))[:-1])
avatar.report(avatar.arrives(), "it starts")
modes = [stat.S_IMODE(os.stat(path).st_mode) for path in (SOCKET.parent, SOCKET)]
avatar.report(modes == [0o700, 0o600], f"only its own user can reach the socket {[oct(mode) for mode in modes]}")

expect("say returns at once", run("say", "Hello [b]there[/b]", "--from", "Builder", "--mood", "happy", "--for", "20s"), 0, "shown")
avatar.report(shows("Hello [b]there[/b]") and is_ready(), "the bubble appears")
picture = avatar.picture("say")
avatar.report(len(places_of(PAPER, picture)) > 1000, "and is visible")
status = json.loads(run("status", "--json").stdout)
avatar.report(status["doing"] == "talking" and status["waiting"] == 0, f"status tells {status}")
expect("an error says what is right", run("say", "x", "--mood", "odd"), 2, "Moods: calm")
expect("a text may start with a dash", run("say", "--for", "1s", "--", "--json"), 0)
expect("clear", run("clear"), 0)

mark = len(avatar.log())
question = start("ask", "Deploy to production?", "--option", "Deploy", "--option", 'No "way"', "--from", "Builder")
avatar.report(shows("Deploy to production?"), "a question appears")
click_button("last", "ask", mark)
out, _ = question.communicate(timeout=10)
avatar.report((question.returncode, out) == (0, 'No "way"\n'), f"a click answers it: {out!r}")

mark = len(avatar.log())
question = start("ask", "Which one?", "--option", "First", "--option", "Second", "--json")
shows("Which one?", after=mark)
click_button("first", "ask-json", mark)
out, _ = question.communicate(timeout=10)
answer = json.loads(out)
avatar.report((answer["choice"], answer["index"]) == ("First", 0), f"also as JSON: {answer}")

result = run("ask", "Anybody?", "--option", "a", "--option", "b", "--timeout", "2s")
expect("nobody answers", result, 4, "in time")
avatar.report(1.8 < result.seconds < 4, f"after the time that was asked for ({result.seconds:.1f} s)")

mark = len(avatar.log())
question = start("ask", "Still there?", "--option", "a", "--option", "b")
shows("Still there?", after=mark)
question.kill()
avatar.report(shows("none", after=mark), "a question goes away with the program that asked it")

question = start("ask", "Cleared?", "--option", "a", "--option", "b")
time.sleep(0.5)
run("clear")
question.communicate(timeout=10)
avatar.report(question.returncode == 5, "a cleared question exits with 5")

mark = len(avatar.log())
question = start("ask", LONGEST_TEXT[:250], "--from", "W" * 30, *[word for letter in "ABCD" for word in ("--option", letter + "W" * 23)])
is_ready(mark)
picture = avatar.picture("longest")
paper = [place for place in places_of(PAPER, picture) if place[1] < BUBBLE_BOTTOM]
top, left, right = min(y for _, y in paper), min(x for x, _ in paper), max(x for x, _ in paper)
avatar.report(0 < top < 80 and left >= TIGER_LEFT and right <= TIGER_RIGHT, f"the longest question is no wider than the tiger (from {left},{top} to {right})")
run("clear")

mark = len(avatar.log())
question = start("ask", "Ok?", "--option", "A", "--option", "B")
is_ready(mark)
above_the_head = (0, 0, 1200, 236)
paper = places_of(PAPER, avatar.picture("short").crop(above_the_head))
height = max(y for _, y in paper) - min(y for _, y in paper)
avatar.report(height < 125, f"a short question has a small bubble ({height} high with its tail)")
run("clear")
question.communicate(timeout=10)
expect("a question that would run off the window is refused", run("ask", "Delete all?" + "\n" * 230 + ".", "--option", "Yes", "--option", "No"), 2, "does not fit")

for letters in "\u0344", "\u094d", "\u0ddd\u0344", "\u200d\u109d\u109b\u0344":
    run("say", (letters * 250)[:250], "--for", "1s")
    expect(f"a pile of {letters!a} does no harm", run("clear"), 0, "cleared")

keep_asking = True


def ask_what_never_fits():
    text = "Wide words WWWWWWW " * 12 + "\n" * 10
    request = b"".join(word.encode() + b"\0" for word in ("ask", text, "--option", "a" * 24, "--option", "b" * 24))
    while keep_asking:
        try:
            with socket.socket(socket.AF_UNIX) as client:
                client.connect(str(SOCKET))
                client.sendall(b"%d\n" % len(request) + request)
                answers.append(client.makefile("rb").read())
        except OSError:
            pass  # Dropped, as the oldest of too many.


answers = []
threads = [threading.Thread(target=ask_what_never_fits) for _ in range(200)]
for thread in threads:
    thread.start()
time.sleep(1)
toggles = [run("toggle") for _ in range(8)]
keep_asking = False
for thread in threads:
    thread.join()
slowest = max(toggle.seconds for toggle in toggles)
all_refused = bool(answers) and all(b"does not fit" in answer for answer in answers if answer)
avatar.report(all(toggle.returncode == 0 for toggle in toggles) and slowest < 2,
              f"the hide key works while 200 programs ask ({slowest:.1f} s at most, {len(answers)} answers)")
avatar.report(all_refused, "and every one of those questions was refused")

expect("hide", run("hide"), 0)
expect("a message waits while hidden", run("say", "Peekaboo", "--for", "3s"), 0, "hidden")
avatar.report(avatar.is_hidden("hidden"), "nothing is left on the screen")
avatar.report(not avatar.catches_click(344, 520), "a click passes where it was")
mark = len(avatar.log())
expect("show", run("show"), 0)
avatar.report(shows("Peekaboo", 25, mark), "and the message appears")
run("toggle")
expect("the person's hide key wins", run("show"), 6, "only they")
run("toggle")

second = subprocess.run(["godot", "--headless", "--path", "/work"], capture_output=True, text=True, timeout=20)
avatar.report(second.returncode == 1 and "running already" in second.stderr, "a second avatar does not start")

silent = []
for _ in range(40):
    client = socket.socket(socket.AF_UNIX)
    client.connect(str(SOCKET))
    silent.append(client)
result = run("status")
avatar.report(result.returncode == 0 and result.seconds < 4, f"silent programs keep nobody out ({result.seconds:.1f} s)")
for client in silent:
    client.close()

os.kill(avatar.process.pid, 19)
result = run("status")
question = start("ask", "Still there?", "--option", "Yes", "--option", "No")
time.sleep(0.5)
clearing = start("clear")
time.sleep(0.5)
os.kill(avatar.process.pid, 18)
clearing.communicate(timeout=10)
question.communicate(timeout=10)
avatar.report(question.returncode == 5, "clear takes away the question that came before it")
expect("a frozen avatar is not waited for", result, 3, "does not answer")
avatar.report(result.seconds < 7, f"for longer than {result.seconds:.1f} s")
avatar.finish()
