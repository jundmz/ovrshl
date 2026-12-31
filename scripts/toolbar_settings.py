#!/usr/bin/env python3
"""Persist only toolbar tool IDs; never selected text, results or credentials."""
import argparse
import json
import os
from pathlib import Path
import sys
import tempfile

TOOLS = {"copy", "stats", "clean", "uppercase", "lowercase", "image_search",
         "summarize", "explain", "rewrite", "translate"}
DEFAULTS = ["copy", "translate", "summarize", "explain", "rewrite", "image_search"]


def settings_path():
    base = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    if not base.is_absolute():
        base = Path.home() / ".config"
    return base / "mshell/text-toolbar.json"


def validate(data):
    if not isinstance(data, dict) or data.get("version") != 1:
        raise ValueError("Unsupported toolbar settings version.")
    tools = data.get("tools")
    if (not isinstance(tools, list) or len(tools) > len(TOOLS)
            or any(not isinstance(tool, str) or tool not in TOOLS for tool in tools)
            or len(set(tools)) != len(tools)):
        raise ValueError("Toolbar tools must be a list of unique supported tool IDs.")
    return tools


def load(path):
    try:
        with path.open("rb") as stream:
            content = stream.read(8193)
        if len(content) > 8192:
            raise ValueError("Toolbar settings are too large.")
        return validate(json.loads(content))
    except FileNotFoundError:
        return list(DEFAULTS)


def save(path, data):
    tools = validate(data)
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                         prefix=".text-toolbar-", delete=False) as stream:
            temporary = stream.name
            json.dump({"version": 1, "tools": tools}, stream)
            stream.write("\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if temporary and os.path.exists(temporary):
            os.unlink(temporary)
    return tools


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("load", "save"))
    args = parser.parse_args()
    try:
        path = settings_path()
        if args.operation == "load":
            tools = load(path)
        else:
            line = sys.stdin.buffer.readline(8193)
            if len(line) > 8192:
                raise ValueError("Toolbar settings are too large.")
            tools = save(path, json.loads(line))
        response = {"ok": True, "tools": tools}
    except (OSError, ValueError, UnicodeError):
        response = {"ok": False, "error": "Could not read/save toolbar settings. Check ~/.config/mshell/text-toolbar.json and its permissions."}
    print(json.dumps(response))


if __name__ == "__main__":
    main()
