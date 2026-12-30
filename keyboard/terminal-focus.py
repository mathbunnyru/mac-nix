"""Tells kanata whether a terminal has focus. Installed by keyboard/default.nix.

KWin's terminal-focus script calls SetTerminal over D-Bus on every focus change;
this holds kanata's `terminal` virtual key down while a terminal has focus.
Usage: terminal-focus <D-Bus name> <kanata's TCP port>
kanata's TCP protocol: https://github.com/jtroo/kanata/blob/main/tcp_protocol/src/lib.rs
"""

import asyncio
import json
import sys

from dbus_fast.aio import MessageBus
from dbus_fast.service import ServiceInterface, method


class TerminalFocus(ServiceInterface):
    def __init__(self, name):
        super().__init__(name)
        self.terminal = False
        self.kanata = None  # the connection's writer, while connected

    @method()
    def SetTerminal(self, terminal: "b"):  # noqa: F821 (a D-Bus signature)
        self.terminal = terminal
        self.send()

    def send(self):
        if self.kanata:
            action = "Press" if self.terminal else "Release"
            message = {"ActOnFakeKey": {"name": "terminal", "action": action}}
            self.kanata.write(json.dumps(message).encode() + b"\n")


async def connect(focus, port):
    """Stays connected to kanata, which forgets the key when it restarts."""
    while True:
        try:
            reader, writer = await asyncio.open_connection("127.0.0.1", port)
        except OSError:
            await asyncio.sleep(1)
            continue
        focus.kanata = writer
        focus.send()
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
    focus = TerminalFocus(name)
    bus = await MessageBus().connect()
    bus.export("/", focus)
    await bus.request_name(name)
    await connect(focus, port)


asyncio.run(main(sys.argv[1], int(sys.argv[2])))
