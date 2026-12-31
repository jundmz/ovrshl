#!/usr/bin/env python3
"""Offline selection fixture. Never reads the actual desktop clipboard."""
import os
import sys
import time

mode = os.environ.get("OVRSHL_TEST_SELECTION_MODE", "text")
if mode == "missing":
    sys.stderr.write("private diagnostic that must not be exposed")
    sys.exit(1)
if mode == "timeout":
    time.sleep(10)
if mode == "oversized":
    sys.stdout.write("x" * 64001)
elif mode == "invalid":
    sys.stdout.buffer.write(b"\xff\xfe")
elif mode == "empty":
    pass
else:
    sys.stdout.write("primary test text" if "--primary" in sys.argv else "clipboard test text")
