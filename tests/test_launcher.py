import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class LauncherTest(unittest.TestCase):
    def test_explicit_binary_and_arguments_from_another_directory(self):
        with tempfile.TemporaryDirectory() as temp:
            binary = Path(temp) / "fake qs"
            binary.write_text(f"#!{sys.executable}\nimport json, sys\nprint(json.dumps(sys.argv[1:]))\n")
            binary.chmod(0o700)
            env = dict(os.environ, QS_BIN=str(binary))
            for args in ([], ["ipc", "call", "shell", "toolbar"], ["a b", "$(not-a-command)"]):
                result = subprocess.run(["bash", str(ROOT / "scripts/mshell.sh"), *args],
                                        cwd=temp, env=env, capture_output=True, text=True, timeout=5)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(json.loads(result.stdout), ["-p", str(ROOT), *args])

    def test_invalid_override_does_not_start_another_binary(self):
        result = subprocess.run(["bash", str(ROOT / "scripts/mshell.sh")],
                                env=dict(os.environ, QS_BIN="/nonexistent/mshell-test-qs"),
                                capture_output=True, text=True, timeout=5)
        self.assertEqual(result.returncode, 127)
        self.assertIn("executable not found", result.stderr)


if __name__ == "__main__":
    unittest.main()
