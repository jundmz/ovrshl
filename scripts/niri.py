#!/usr/bin/env python3
"""Minimal niri workspace IPC adapter. Never emit window titles or app data."""
import argparse
import json
import os
import socket
import sys


def apply_event(workspaces, event):
    if "WorkspacesChanged" in event:
        return event["WorkspacesChanged"]["workspaces"]
    result = [dict(workspace) for workspace in workspaces]
    if "WorkspaceActivated" in event:
        change = event["WorkspaceActivated"]
        target = next((w for w in result if w["id"] == change["id"]), None)
        if target is None:
            return workspaces
        for workspace in result:
            if workspace["output"] == target["output"]:
                workspace["is_active"] = workspace["id"] == target["id"]
            if change["focused"]:
                workspace["is_focused"] = workspace["id"] == target["id"]
        return result
    if "WorkspaceUrgencyChanged" in event:
        change = event["WorkspaceUrgencyChanged"]
        for workspace in result:
            if workspace["id"] == change["id"]:
                workspace["is_urgent"] = change["urgent"]
        return result
    return workspaces


def rows(workspaces):
    return [{"id": w["id"], "name": w.get("name") or str(w["idx"]),
             "output": w.get("output") or "", "active": w["is_active"],
             "focused": w["is_focused"], "urgent": w.get("is_urgent", False)}
            for w in sorted(workspaces, key=lambda w: (w.get("output") or "", w["idx"]))]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--activate", type=int, help="Focus a workspace by its stable ID")
    args = parser.parse_args()
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
            connection.settimeout(3)
            connection.connect(os.environ["NIRI_SOCKET"])
            request = ("EventStream" if args.activate is None else
                       {"Action": {"FocusWorkspace": {"reference": {"Id": args.activate}}}})
            connection.sendall((json.dumps(request) + "\n").encode())
            with connection.makefile("r") as stream:
                reply = json.loads(stream.readline())
                if "Err" in reply:
                    raise RuntimeError(reply["Err"])
                if args.activate is not None:
                    return
                connection.settimeout(None)
                workspaces = []
                for line in stream:
                    updated = apply_event(workspaces, json.loads(line))
                    if updated is not workspaces:
                        workspaces = updated
                        print(json.dumps(rows(workspaces)), flush=True)
    except (OSError, KeyError, ValueError, RuntimeError) as error:
        print(f"niri IPC: {error}", file=sys.stderr)
        sys.exit(1)
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
