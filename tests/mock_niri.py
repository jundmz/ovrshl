#!/usr/bin/env python3
"""Read-only fake niri socket for the isolated layer-shell smoke test."""
import json
import os
import socket

workspaces = [
    dict(id=1, idx=1, name="Test one", output="HEADLESS-1", is_active=True, is_focused=True),
    dict(id=2, idx=2, name=None, output="HEADLESS-1", is_active=False, is_focused=False),
    dict(id=3, idx=1, name="Test two", output="HEADLESS-2", is_active=True, is_focused=False),
    dict(id=4, idx=1, name="Test three", output="HEADLESS-3", is_active=True, is_focused=False),
]
with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as server:
    server.bind(os.environ["NIRI_SOCKET"])
    server.listen()
    while True:
        connection, _ = server.accept()
        with connection, connection.makefile("r") as stream:
            request = json.loads(stream.readline())
            if request == "EventStream":
                connection.sendall((json.dumps({"Ok": "Handled"}) + "\n").encode())
                connection.sendall((json.dumps({"WorkspacesChanged": {"workspaces": workspaces}}) + "\n").encode())
                stream.read()
            else:
                connection.sendall(b'{"Err":"Actions disabled in smoke test"}\n')
