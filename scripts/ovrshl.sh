#!/usr/bin/env bash
# Stable project entry point for startup and compositor IPC bindings.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if [[ -n "${QS_BIN:-}" ]]; then
    binary="$QS_BIN"
elif command -v qs >/dev/null 2>&1; then
    binary=qs
elif [[ -x "$root/.cache/bin/qs" ]]; then
    binary="$root/.cache/bin/qs"
else
    printf '%s\n' 'Quickshell is not available. Install it on PATH or set QS_BIN to its executable path.' >&2
    exit 127
fi
if ! command -v "$binary" >/dev/null 2>&1; then
    printf 'Quickshell executable not found: %s\n' "$binary" >&2
    exit 127
fi
exec "$binary" -p "$root" "$@"
