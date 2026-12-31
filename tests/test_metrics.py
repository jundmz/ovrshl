import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("metrics", Path(__file__).resolve().parents[1] / "scripts/metrics.py")
metrics = importlib.util.module_from_spec(spec)
spec.loader.exec_module(metrics)


class MetricsTest(unittest.TestCase):
    def test_cpu_excludes_guest_double_counting(self):
        self.assertEqual(metrics.cpu_ticks("cpu 100 20 30 400 50 6 7 8 90 10\n"), (621, 450))

    def test_cpu_delta(self):
        self.assertEqual(metrics.cpu_percent((100, 50), (200, 75)), 75)
        self.assertIsNone(metrics.cpu_percent(None, (200, 75)))
        self.assertIsNone(metrics.cpu_percent((200, 75), (100, 50)))
        self.assertIsNone(metrics.cpu_percent((100, 50), (100, 50)))

    def test_memory_prefers_available(self):
        result = metrics.memory_usage("MemTotal: 1000 kB\nMemAvailable: 600 kB\nMemFree: 100 kB\n")
        self.assertEqual(result["percent"], 40)
        self.assertEqual(result["used"], 400 * 1024)

    def test_memory_fallback(self):
        self.assertEqual(metrics.memory_usage("MemTotal: 1000 kB\nMemFree: 100 kB\nBuffers: 100 kB\nCached: 200 kB\n")["percent"], 60)

    def test_no_battery(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(metrics.batteries(Path(root)), [])

    def test_battery_and_missing_device(self):
        with tempfile.TemporaryDirectory() as root:
            battery = Path(root) / "BAT0"
            battery.mkdir()
            for key, value in {"type": "Battery", "capacity": "83", "status": "Charging"}.items():
                (battery / key).write_text(value)
            broken = Path(root) / "BAT1"
            broken.mkdir()
            (broken / "type").write_text("Battery")
            self.assertEqual(metrics.batteries(Path(root)), [{"name": "BAT0", "percent": 83, "status": "Charging"}])
            (battery / "present").write_text("0")
            self.assertEqual(metrics.batteries(Path(root)), [])

    def test_missing_proc_is_nonfatal(self):
        with tempfile.TemporaryDirectory() as root:
            result, current = metrics.snapshot(proc=Path(root), power=Path(root), disk_path=root + "/missing")
            self.assertIsNone(current)
            self.assertIsNone(result["cpu"])
            self.assertIsNone(result["memory"])
            self.assertIsNone(result["storage"])
            self.assertEqual(len(result["errors"]), 3)


if __name__ == "__main__":
    unittest.main()
