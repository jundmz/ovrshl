import importlib.util
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, ROOT / path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


selection = load_module("selection", "scripts/selection.py")
settings = load_module("toolbar_settings", "scripts/toolbar_settings.py")


class SelectionTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        binary = Path(self.temp.name) / "wl-paste"
        # An explicit interpreter also works on systems without python3 on PATH.
        binary.write_text(f"#!{sys.executable}\n" + (ROOT / "tests/mock_wl_paste.py").read_text().split("\n", 1)[1])
        binary.chmod(0o700)
        environment = patch.dict(os.environ, {"PATH": self.temp.name, "MSHELL_TEST_SELECTION_MODE": "text"})
        environment.start()
        self.addCleanup(environment.stop)

    def test_primary_and_explicit_clipboard_are_distinct(self):
        self.assertEqual(selection.read_selection("primary"), "primary test text")
        self.assertEqual(selection.read_selection("clipboard"), "clipboard test text")

    def test_no_silent_clipboard_fallback(self):
        with patch.dict(os.environ, {"MSHELL_TEST_SELECTION_MODE": "missing"}):
            with self.assertRaisesRegex(ValueError, "No readable text") as error:
                selection.read_selection("primary")
        self.assertNotIn("private diagnostic", str(error.exception))

    def test_empty_invalid_and_oversized(self):
        for mode in ("empty", "invalid", "oversized"):
            with self.subTest(mode=mode), patch.dict(os.environ, {"MSHELL_TEST_SELECTION_MODE": mode}):
                with self.assertRaises(ValueError):
                    selection.read_selection("primary")

    def test_timeout_is_bounded_and_reaps_child(self):
        start = time.monotonic()
        with patch.dict(os.environ, {"MSHELL_TEST_SELECTION_MODE": "timeout"}):
            with self.assertRaisesRegex(ValueError, "timed out"):
                selection.read_selection("primary", timeout=0.1)
        self.assertLess(time.monotonic() - start, 2)

    def test_missing_wl_clipboard(self):
        with patch.dict(os.environ, {"PATH": "/nonexistent"}):
            with self.assertRaisesRegex(ValueError, "Install wl-clipboard"):
                selection.read_selection("primary")

    def test_unknown_source(self):
        with self.assertRaises(ValueError):
            selection.read_selection("watch")


class ToolbarSettingsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / "mshell/text-toolbar.json"

    def test_default_without_creating_file(self):
        self.assertEqual(settings.load(self.path), settings.DEFAULTS)
        self.assertFalse(self.path.exists())

    def test_save_order_remove_and_empty(self):
        for tools in (["translate", "copy", "stats"], ["stats"], []):
            settings.save(self.path, {"version": 1, "tools": tools})
            self.assertEqual(settings.load(self.path), tools)
            self.assertEqual(stat.S_IMODE(self.path.stat().st_mode), 0o600)
        self.assertEqual(list(self.path.parent.glob(".text-toolbar-*")), [])

    def test_reject_unknown_duplicate_invalid_before_write(self):
        settings.save(self.path, {"version": 1, "tools": ["copy"]})
        before = self.path.read_bytes()
        for tools in (["exec arbitrary"], ["copy", "copy"], [None], "copy", [{}]):
            with self.assertRaises(ValueError):
                settings.save(self.path, {"version": 1, "tools": tools})
            self.assertEqual(self.path.read_bytes(), before)

    def test_corrupt_settings_not_overwritten(self):
        self.path.parent.mkdir()
        for content in (b"not json", b"x" * 8193, b'[]', b'{"version":2,"tools":[]}'):
            self.path.write_bytes(content)
            with self.assertRaises(ValueError):
                settings.load(self.path)
            self.assertEqual(self.path.read_bytes(), content)

    def test_config_path(self):
        with patch.dict(os.environ, {"XDG_CONFIG_HOME": self.temp.name}):
            self.assertEqual(settings.settings_path(), self.path)

    def test_only_tool_ids_persisted(self):
        settings.save(self.path, {"version": 1, "tools": ["copy"], "text": "private"})
        self.assertEqual(json.loads(self.path.read_text()), {"version": 1, "tools": ["copy"]})


if __name__ == "__main__":
    unittest.main()
