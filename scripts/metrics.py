#!/usr/bin/env python3
"""Read-only Linux metrics as newline-delimited JSON. No third-party packages."""
import argparse
import json
from pathlib import Path
import shutil
import time


def cpu_ticks(text):
    fields = text.splitlines()[0].split()
    if not fields or fields[0] != "cpu" or len(fields) < 5:
        raise ValueError("Missing aggregate CPU counters")
    # guest and guest_nice are already counted in user/nice.
    values = [int(value) for value in fields[1:9]]
    idle = values[3] + (values[4] if len(values) > 4 else 0)
    return sum(values), idle


def cpu_percent(previous, current):
    if previous is None:
        return None
    total = current[0] - previous[0]
    idle = current[1] - previous[1]
    if total <= 0 or idle < 0:
        return None
    return round(max(0, min(100, 100 * (total - idle) / total)), 1)


def memory_usage(text):
    values = {}
    for line in text.splitlines():
        key, value = line.split(":", 1)
        values[key] = int(value.split()[0]) * 1024
    total = values["MemTotal"]
    available = values.get("MemAvailable")
    if available is None:
        available = sum(values.get(key, 0) for key in ("MemFree", "Buffers", "Cached"))
    used = max(0, min(total, total - available))
    return {"used": used, "total": total, "percent": round(100 * used / total, 1) if total else None}


def batteries(root):
    result = []
    for device in sorted(root.glob("*")):
        try:
            if (device / "type").read_text().strip() != "Battery":
                continue
            if (device / "present").exists() and (device / "present").read_text().strip() == "0":
                continue
            result.append({"name": device.name,
                           "percent": max(0, min(100, int((device / "capacity").read_text()))),
                           "status": (device / "status").read_text().strip()})
        except (OSError, ValueError):
            continue
    return result


def snapshot(previous=None, proc=Path("/proc"), power=Path("/sys/class/power_supply"), disk_path="/"):
    result = {"cpu": None, "memory": None, "storage": None, "batteries": [], "errors": []}
    current = None
    try:
        current = cpu_ticks((proc / "stat").read_text())
        result["cpu"] = cpu_percent(previous, current)
    except (OSError, ValueError, IndexError) as error:
        result["errors"].append(f"CPU: {error}")
    try:
        result["memory"] = memory_usage((proc / "meminfo").read_text())
    except (OSError, ValueError, KeyError, IndexError) as error:
        result["errors"].append(f"Memory: {error}")
    try:
        disk = shutil.disk_usage(disk_path)
        result["storage"] = {"path": disk_path, "used": disk.used, "total": disk.total,
                             "percent": round(100 * disk.used / disk.total, 1) if disk.total else None}
    except OSError as error:
        result["errors"].append(f"Storage: {error}")
    result["batteries"] = batteries(power)
    return result, current


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--once", action="store_true")
    parser.add_argument("--interval", type=float, default=2)
    parser.add_argument("--disk", default="/")
    args = parser.parse_args()
    if args.interval < 0.1:
        parser.error("--interval must be at least 0.1 seconds")
    previous = None
    try:
        if args.once:
            _, previous = snapshot(disk_path=args.disk)
            time.sleep(0.1)
        while True:
            data, previous = snapshot(previous, disk_path=args.disk)
            print(json.dumps(data), flush=True)
            if args.once:
                break
            time.sleep(args.interval)
    except (KeyboardInterrupt, BrokenPipeError):
        pass


if __name__ == "__main__":
    main()
