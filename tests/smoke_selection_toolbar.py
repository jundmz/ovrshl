"""Offline UI test; launched only in smoke.sh's isolated runtime with mock wl-paste."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

root = Path(__file__).resolve().parents[1]
harness = root / ".cache/tests/toolbar-harness"
files = ["panels/SelectionToolbar.qml", "panels/TextActions.qml", "services/SelectionCapture.qml",
         "services/ToolbarSettings.qml", "services/TextProcessor.qml", "services/TextToolCatalog.js",
         "scripts/selection.py", "scripts/toolbar_settings.py", "scripts/text_actions.py"]
for name in files:
    (harness / name).parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(root / name, harness / name)
shutil.copyfile(root / "tests/selection_toolbar.qml", harness / "shell.qml")
qs = os.environ["QS_BIN"]
config = str(harness / "shell.qml")


def ipc(*args):
    return subprocess.run([qs, "-p", config, "ipc", "call", "toolbartest", *args],
                          text=True, capture_output=True, timeout=5)


def wait_for(predicate):
    for _ in range(100):
        response = ipc("status")
        if response.returncode == 0:
            state = json.loads(response.stdout)
            if predicate(state):
                return state
        time.sleep(0.05)
    raise AssertionError("Toolbar state did not become ready")


with (root / ".cache/tests/selection-toolbar.log").open("w") as log:
    proc = subprocess.Popen([qs, "-p", config, "--no-color"], stdout=log, stderr=log)
    try:
        wait_for(lambda s: not s["settingsBusy"])
        ipc("open").check_returncode()
        state = wait_for(lambda s: s["visible"] and not s["capturing"] and s["geometry"])
        assert state["capturedLength"] == len("primary test text"), state
        ipc("choose", "uppercase").check_returncode()
        wait_for(lambda s: s["action"] == "uppercase" and not s["processing"] and s["geometry"])
        # External action must show a consent/preview UI, never run automatically.
        ipc("choose", "translate").check_returncode()
        state = wait_for(lambda s: s["action"] == "translate")
        assert not state["processing"], state
        ipc("configure").check_returncode()
        wait_for(lambda s: s["editing"] and s["geometry"])
        # Also test preference mutation/persistence through the actual QML service.
        ipc("customize").check_returncode()
        state = wait_for(lambda s: not s["settingsBusy"] and s["settingsMessage"] == "Tools saved")
        assert "stats" in state["tools"] and "copy" not in state["tools"], state
        stored = json.loads((Path(os.environ["XDG_CONFIG_HOME"]) / "ovrshl/text-toolbar.json").read_text())
        assert stored == {"version": 1, "tools": state["tools"]}, stored
        ipc("close").check_returncode()
        state = wait_for(lambda s: not s["visible"])
        assert state["capturedLength"] == 0 and not state["action"], state
        # Repeat capture/cancel cycles to catch stale responses reopening the toolbar.
        for _ in range(3):
            ipc("open").check_returncode()
            ipc("close").check_returncode()
            time.sleep(0.15)
            state = wait_for(lambda s: not s["capturing"])
            assert not state["visible"] and state["capturedLength"] == 0, state
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
print("Selection toolbar smoke passed: capture, expanded tools, consent, settings, geometry and dismissal.")
