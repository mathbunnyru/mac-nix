"""Tells kanata which kind of app has focus. Installed by keyboard/default.nix.

KWin's app-focus script calls SetApp over D-Bus on every focus change,
with the app's kind ("terminal", "files") or "" for any other app;
this holds kanata's virtual key of that name down while the app has focus.
Usage: app-focus <D-Bus name> <kanata's TCP port>
kanata's TCP protocol: https://github.com/jtroo/kanata/blob/main/tcp_protocol/src/lib.rs
"""

import asyncio
import json
import sys

from dbus_fast.aio import MessageBus
from dbus_fast.service import ServiceInterface, method


class AppFocus(ServiceInterface):
    def __init__(self, name):
        super().__init__(name)
        self.app = ""
        self.kanata = None  # the connection's writer, while connected

    @method()
    def SetApp(self, app: "s"):  # noqa: F821 (a D-Bus signature)
        if app != self.app:
            self.send(self.app, "Release")
            self.app = app
            self.send(app, "Press")

    def send(self, key, action):
        if self.kanata and key:
            message = {"ActOnFakeKey": {"name": key, "action": action}}
            self.kanata.write(json.dumps(message).encode() + b"\n")


async def connect(focus, port):
    """Stays connected to kanata, which forgets the keys when it restarts."""
    while True:
        try:
            reader, writer = await asyncio.open_connection("127.0.0.1", port)
        except OSError:
            await asyncio.sleep(1)
            continue
        focus.kanata = writer
        focus.send(focus.app, "Press")
        try:
            # Read kanata's replies and layer changes, so its writes never block.
            while await reader.read(65536):
                pass
        except OSError:
            pass
        focus.kanata = None
        writer.close()
        await asyncio.sleep(1)


async def main(name, port):
    focus = AppFocus(name)
    bus = await MessageBus().connect()
    bus.export("/", focus)
    await bus.request_name(name)
    await connect(focus, port)


asyncio.run(main(sys.argv[1], int(sys.argv[2])))
