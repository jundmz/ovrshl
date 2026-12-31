import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location("niri", Path(__file__).resolve().parents[1] / "scripts/niri.py")
niri = importlib.util.module_from_spec(spec)
spec.loader.exec_module(niri)


class NiriTest(unittest.TestCase):
    def setUp(self):
        self.workspaces = [
            dict(id=1, idx=1, output="DP-1", is_active=True, is_focused=True),
            dict(id=2, idx=2, output="DP-1", is_active=False, is_focused=False),
            dict(id=3, idx=1, output="DP-2", is_active=True, is_focused=False),
        ]

    def test_activation_is_per_monitor(self):
        updated = niri.apply_event(self.workspaces, {"WorkspaceActivated": {"id": 2, "focused": True}})
        self.assertEqual([w["is_active"] for w in updated], [False, True, True])
        self.assertEqual([w["is_focused"] for w in updated], [False, True, False])
        self.assertTrue(self.workspaces[0]["is_active"])

    def test_activation_without_focus(self):
        updated = niri.apply_event(self.workspaces, {"WorkspaceActivated": {"id": 2, "focused": False}})
        self.assertTrue(updated[0]["is_focused"])

    def test_replacement_removes_old_outputs(self):
        replacement = [self.workspaces[0]]
        self.assertEqual(niri.apply_event(self.workspaces, {"WorkspacesChanged": {"workspaces": replacement}}), replacement)

    def test_urgent(self):
        updated = niri.apply_event(self.workspaces, {"WorkspaceUrgencyChanged": {"id": 2, "urgent": True}})
        self.assertTrue(updated[1]["is_urgent"])

    def test_ignores_window_events(self):
        self.assertIs(niri.apply_event(self.workspaces, {"WindowsChanged": {"windows": []}}), self.workspaces)

    def test_normalized_rows(self):
        self.workspaces[0]["active_window_id"] = 123
        normalized = niri.rows(self.workspaces)
        self.assertEqual(normalized[0]["name"], "1")
        self.assertNotIn("active_window_id", normalized[0])


if __name__ == "__main__":
    unittest.main()
