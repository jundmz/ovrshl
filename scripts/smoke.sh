#!/usr/bin/env bash
# Isolated layer-shell smoke test. Requires sway (headless), qs and dbus-run-session.
# Does not use the real desktop's Wayland socket, D-Bus or PipeWire connection.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
export MSHELL_TEST_ROOT="$root"
export QS_BIN="${QS_BIN:-qs}"
export SWAY_BIN="${SWAY_BIN:-sway}"
export NOTIFY_SEND_BIN="${NOTIFY_SEND_BIN:-notify-send}"
exec dbus-run-session -- bash <<'TEST'
set -euo pipefail
runtime=$(mktemp -d)
chmod 700 "$runtime"
export XDG_RUNTIME_DIR="$runtime"
export XDG_CONFIG_HOME="$runtime/config"
mkdir -p "$runtime/bin" "$XDG_CONFIG_HOME"
# The toolbar tests must never read the real primary selection or clipboard.
ln -s "$MSHELL_TEST_ROOT/tests/mock_wl_paste.py" "$runtime/bin/wl-paste"
export PATH="$runtime/bin:$PATH"
unset MSHELL_TEST_SELECTION_MODE
unset WAYLAND_DISPLAY DISPLAY SWAYSOCK NIRI_SOCKET HYPRLAND_INSTANCE_SIGNATURE PIPEWIRE_REMOTE
export QT_QPA_PLATFORM=wayland
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=3
export MSHELL_MAIN_MONITORS=HEADLESS-1
export MSHELL_NOTIFICATIONS=1
sway_pid=""
qs_pid=""
niri_pid=""
cleanup() {
    [[ -z "$qs_pid" ]] || kill "$qs_pid" 2>/dev/null || true
    [[ -z "$sway_pid" ]] || kill "$sway_pid" 2>/dev/null || true
    [[ -z "$niri_pid" ]] || kill "$niri_pid" 2>/dev/null || true
    wait 2>/dev/null || true
    rm -rf "$runtime"
}
trap cleanup EXIT
mkdir -p "$MSHELL_TEST_ROOT/.cache/tests"
logs="$MSHELL_TEST_ROOT/.cache/tests"
printf 'output * mode 1280x720\n' > "$runtime/sway.conf"
"$SWAY_BIN" --unsupported-gpu -c "$runtime/sway.conf" > "$logs/sway.log" 2>&1 &
sway_pid=$!
for _ in {1..50}; do
    socket=$(find "$runtime" -maxdepth 1 -type s -name 'wayland-*' -print -quit)
    [[ -z "$socket" ]] || break
    sleep 0.1
done
if [[ -z "${socket:-}" ]]; then
    printf 'Headless sway failed; see %s/sway.log\n' "$logs"
    exit 1
fi
export WAYLAND_DISPLAY="${socket##*/}"
export NIRI_SOCKET="$runtime/mock-niri.sock"
python3 "$MSHELL_TEST_ROOT/tests/mock_niri.py" &
niri_pid=$!
for _ in {1..50}; do
    [[ ! -S "$NIRI_SOCKET" ]] || break
    sleep 0.1
done
"$QS_BIN" -p "$MSHELL_TEST_ROOT" --no-color > "$logs/shell.log" 2>&1 &
qs_pid=$!
ready=false
for _ in {1..50}; do
    if grep -q 'Configuration Loaded' "$logs/shell.log" && "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell close >/dev/null 2>&1; then
        ready=true
        break
    fi
    kill -0 "$qs_pid" 2>/dev/null || break
    sleep 0.1
done
if [[ "$ready" != true ]]; then
    printf 'Shell failed to start; see %s/shell.log\n' "$logs"
    exit 1
fi
for panel in palette performance mixer notifications help power text; do
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell open "$panel"
    sleep 0.5
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; assert json.load(sys.stdin)["panel"] == sys.argv[1]' "$panel"
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell close
done
if command -v "$NOTIFY_SEND_BIN" >/dev/null; then
    "$NOTIFY_SEND_BIN" -t 1000 "mshell smoke test" "<b>Plain text body</b>"
    sleep 0.2
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell open notifications
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; assert json.load(sys.stdin)["notifications"] == 1'
    sleep 1.5
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; assert json.load(sys.stdin)["notifications"] == 0'
else
    printf 'Skipping notification delivery test: notify-send unavailable.\n'
fi
"$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell close
"$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; s=json.load(sys.stdin); assert s["screens"] == 3 and s["workspaces"] == 4 and s["metricsReady"], s'
"$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c '
import json,sys
bars = {b["screen"]: b for b in json.load(sys.stdin)["bars"]}
assert len(bars) == 3, bars
main = bars["HEADLESS-1"]
assert (main["edge"], main["width"], main["height"], main["workspaces"]) == ("bottom", 1280, 34, [1, 2]), main
for output, ids in [("HEADLESS-2", [3]), ("HEADLESS-3", [4])]:
    side = bars[output]
    assert (side["edge"], side["width"], side["height"], side["workspaces"]) == ("left", 22, 720, ids), side
'
for action in toolbar clipboardToolbar; do
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell "$action"
    ready=false
    for _ in {1..50}; do
        if "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; s=json.load(sys.stdin); sys.exit(0 if s["toolbarVisible"] and not s["toolbarCapturing"] and s["toolbarGeometryValid"] else 1)'; then
            ready=true
            break
        fi
        sleep 0.1
    done
    [[ "$ready" == true ]] || exit 1
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell close
    "$QS_BIN" -p "$MSHELL_TEST_ROOT" ipc call shell status | python3 -c 'import json,sys; assert not json.load(sys.stdin)["toolbarVisible"]'
done
python3 "$MSHELL_TEST_ROOT/tests/smoke_text_processor.py"
python3 "$MSHELL_TEST_ROOT/tests/smoke_selection_toolbar.py"
sleep 2
if grep -E 'ERROR:|ReferenceError|TypeError|binding loop|Binding loop|Cannot assign|Unable to assign' "$logs/shell.log" "$logs/text-processor.log" "$logs/selection-toolbar.log"; then
    exit 1
fi
printf 'Headless panel smoke test passed. Logs: %s\n' "$logs"
TEST
