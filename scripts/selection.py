#!/usr/bin/env python3
"""Read a Wayland text selection once, only when explicitly invoked."""
import argparse
import json
import os
import selectors
import signal
import subprocess
import sys
import time

MAX_BYTES = 64_000
MAX_CHARS = 16_000


def read_selection(source, timeout=3):
    if source not in ("primary", "clipboard"):
        raise ValueError("Unknown selection source.")
    command = ["wl-paste", "--no-newline", "--type", "text"]
    if source == "primary":
        command.append("--primary")
    try:
        with subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                              stderr=subprocess.DEVNULL) as process:
            try:
                data = bytearray()
                deadline = time.monotonic() + timeout
                with selectors.DefaultSelector() as selector:
                    selector.register(process.stdout, selectors.EVENT_READ)
                    while True:
                        remaining = deadline - time.monotonic()
                        if remaining <= 0 or not selector.select(remaining):
                            raise ValueError("Selection read timed out. Copy text and use Clipboard tools instead.")
                        chunk = os.read(process.stdout.fileno(), min(8192, MAX_BYTES + 1 - len(data)))
                        if not chunk:
                            break
                        data.extend(chunk)
                        if len(data) > MAX_BYTES:
                            raise ValueError("Selection is too large (maximum 16,000 characters).")
                if process.wait(timeout=max(0.01, deadline - time.monotonic())) != 0:
                    raise ValueError("No readable text selection. Copy text and use Clipboard tools or Paste clipboard.")
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
    except FileNotFoundError as error:
        raise ValueError("Install wl-clipboard for selection capture, or use Paste clipboard in the toolbar.") from error
    except subprocess.TimeoutExpired as error:
        raise ValueError("Selection read timed out.") from error
    try:
        text = data.decode("utf-8")
    except UnicodeError as error:
        raise ValueError("Selection is not UTF-8 text. Copy plain text instead.") from error
    if not text.strip():
        raise ValueError("No text selected. Copy text and use Clipboard tools or Paste clipboard.")
    if len(text) > MAX_CHARS:
        raise ValueError("Selection is too large (maximum 16,000 characters).")
    return text


def main():
    def stop(_signum, _frame):
        # Unwind read_selection's finally block so wl-paste is reaped too.
        raise SystemExit(0)
    signal.signal(signal.SIGTERM, stop)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", choices=("primary", "clipboard"))
    args = parser.parse_args()
    try:
        response = {"ok": True, "text": read_selection(args.source), "source": args.source}
    except (ValueError, OSError) as error:
        message = str(error) if isinstance(error, ValueError) else "Could not read the selection."
        response = {"ok": False, "text": "", "error": message}
    print(json.dumps(response, ensure_ascii=True))


if __name__ == "__main__":
    main()
