"""Run only inside scripts/smoke.sh's private runtime and D-Bus session."""
import json
import os
from pathlib import Path
import subprocess
import shutil
import time

root = Path(__file__).resolve().parents[1]
qs = os.environ["QS_BIN"]
# Quickshell scans types only below its config directory. Build an isolated
# fixture tree rather than importing services from outside that directory.
harness = root / ".cache/tests/text-harness"
for directory in ["services", "scripts"]:
    (harness / directory).mkdir(parents=True, exist_ok=True)
shutil.copyfile(root / "tests/text_processor.qml", harness / "shell.qml")
shutil.copyfile(root / "services/TextProcessor.qml", harness / "services/TextProcessor.qml")
shutil.copyfile(root / "services/TextToolCatalog.js", harness / "services/TextToolCatalog.js")
shutil.copyfile(root / "scripts/text_actions.py", harness / "scripts/text_actions.py")
config = str(harness / "shell.qml")
env = dict(os.environ, MSHELL_TEXT_PROCESSOR=str(root / "tests/mock_text_processor.py"),
           MSHELL_TEXT_DESTINATION="Offline test fixture")


def ipc(*args):
    return subprocess.run([qs, "-p", config, "ipc", "call", "texttest", *args],
                          capture_output=True, text=True, timeout=5)


def status():
    response = ipc("status")
    response.check_returncode()
    return json.loads(response.stdout)


def finished():
    for _ in range(100):
        state = status()
        if not state["busy"]:
            return state
        time.sleep(0.05)
    raise AssertionError("Text processor did not finish")


def run(action, consent="false"):
    ipc("run", action, consent).check_returncode()
    return finished()


with (root / ".cache/tests/text-processor.log").open("w") as log:
    proc = subprocess.Popen([qs, "-p", config, "--no-color"], env=env, stdout=log, stderr=log)
    try:
        for _ in range(100):
            if ipc("status").returncode == 0:
                break
            if proc.poll() is not None:
                raise AssertionError("Text processor harness failed to start")
            time.sleep(0.05)
        else:
            raise AssertionError("Text processor harness IPC did not start")
        state = run("stats")
        assert "Words: 2" in state["result"] and not state["error"], state
        state = run("image_search")
        assert state["url"].startswith("https://www.google.com/search?") and not state["error"], state
        state = run("summarize")
        assert state["error"] and not state["result"], state
        state = run("summarize", "true")
        assert state["result"] == "Mock result: hello world" and not state["error"], state
        state = run("translate", "true")
        assert "Invalid processor response" in state["error"] and not state["result"], state
        ipc("run", "explain", "true").check_returncode()
        assert status()["busy"]
        ipc("cancel").check_returncode()
        state = finished()
        assert "Cancelled" in state["error"] and not state["result"], state
        state = run("uppercase")
        assert state["result"] == "HELLO WORLD" and not state["error"], state
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
print("Text processor smoke passed: local, external consent, malformed response, cancellation and retry.")
