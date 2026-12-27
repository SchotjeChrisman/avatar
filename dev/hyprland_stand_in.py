"""Plays Hyprland's request socket for checks on another desktop."""

import json
import os
import re
import socketserver
import threading
import time
from pathlib import Path

INSTANCE = "stand-in"
ORDER = re.compile(r'dispatch hl\.dsp\.window\.(move|resize)\(\{ x = (-?\d+), y = (-?\d+), window = "pid:(\d+)" \}\)')


class HyprlandStandIn:
    environment = {"HYPRLAND_INSTANCE_SIGNATURE": INSTANCE}

    def __init__(self):
        self.cursor = [1100, 400]
        self.corner = [100, 0]
        self.size = [500, 720]
        self.screens = [(0, 0, 1920, 1200)]
        self.other_window_fullscreen = 0
        self.other_window_keeps_screen_on = False
        self.other_window_corner = [0, 0]
        self.other_window_size = [1920, 1200]
        self.seconds_to_answer = 0
        self.heard = set()
        self.orders = []
        self.seconds_blocked = []
        self.avatar_pid = 0
        folder = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / INSTANCE
        folder.mkdir(parents=True, exist_ok=True)
        stand_in = self

        class Handler(socketserver.BaseRequestHandler):
            def handle(self):
                # The real one stops the whole desktop while it waits for this.
                connected_at = time.monotonic()
                request = self.request.recv(1024).decode()
                stand_in.seconds_blocked.append(time.monotonic() - connected_at)
                time.sleep(stand_in.seconds_to_answer)
                answer = stand_in.answer(request)
                try:
                    self.request.sendall(answer.encode())
                except BrokenPipeError:
                    pass  # The avatar gave up on a slow answer, or was closed.

        socketserver.ThreadingUnixStreamServer.request_queue_size = 64
        self.server = socketserver.ThreadingUnixStreamServer(str(folder / ".socket.sock"), Handler)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def answer(self, request):
        order = ORDER.fullmatch(request)
        if order:
            action, x, y, pid = order[1], int(order[2]), int(order[3]), int(order[4])
            self.orders.append((action, x, y))
            if pid != self.avatar_pid:
                return "no such window"
            setattr(self, "corner" if action == "move" else "size", [x, y])
            return "ok"
        self.heard.add(request)
        workspace = {"id": 1, "name": "1"}
        return {
            "cursorpos": f"{self.cursor[0]}, {self.cursor[1]}",
            "j/monitors": json.dumps([
                {"id": index, "x": x, "y": y, "width": width, "height": height, "scale": 1.0, "transform": 0, "activeWorkspace": workspace}
                for index, (x, y, width, height) in enumerate(self.screens)
            ]),
            "j/clients": json.dumps([
                {"at": self.corner, "size": self.size, "pid": self.avatar_pid, "monitor": 0, "workspace": workspace, "fullscreen": 0},
                {"at": self.other_window_corner, "size": self.other_window_size, "pid": 1, "monitor": 0, "workspace": workspace, "fullscreen": self.other_window_fullscreen, "inhibitingIdle": self.other_window_keeps_screen_on},
            ]),
        }.get(request, "unknown request")

    def stop(self):
        self.server.shutdown()
