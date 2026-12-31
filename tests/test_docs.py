import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location("docs", Path(__file__).resolve().parents[1] / "scripts/docs.py")
docs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(docs)


class DocsTest(unittest.TestCase):
    def test_readable_text(self):
        page = docs.PageText()
        page.feed("<h1>Clock</h1><p>Use <code>date</code> &amp; precision.</p>")
        self.assertEqual(page.text(), "Clock\nUse date & precision.")

    def test_omits_script_and_style(self):
        page = docs.PageText()
        page.feed("<style>hidden css</style><script>hidden js</script><p>Visible</p>")
        self.assertEqual(page.text(), "Visible")


if __name__ == "__main__":
    unittest.main()
