#!/usr/bin/env python3
"""Offline fixture for the isolated QML process integration test."""
import json
import sys
import time

request = json.loads(sys.stdin.readline())
if request["action"] == "explain":
    time.sleep(10)
if request["action"] == "translate":
    print("invalid response")
else:
    print(json.dumps({"version": 1, "ok": True, "text": "Mock result: " + request["text"]}))
