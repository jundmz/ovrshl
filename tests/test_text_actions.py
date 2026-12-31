import importlib.util
import io
import json
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch, MagicMock
from urllib.parse import parse_qs, urlparse

ROOT = Path(__file__).resolve().parents[1]


def load(name, relative):
    spec = importlib.util.spec_from_file_location(name, ROOT / relative)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


actions = load("text_actions", "scripts/text_actions.py")
ollama = load("text_processor_ollama", "examples/text_processor_ollama.py")


def request(action="stats", text="Hello world\nمرحبا"):
    return {"version": 1, "action": action, "text": text, "options": {"language": "Arabic"}}


class TextActionsTest(unittest.TestCase):
    def test_statistics(self):
        result = actions.process(request())["text"]
        self.assertIn("Words: 3", result)
        self.assertIn("Lines: 2", result)

    def test_local_transforms(self):
        self.assertEqual(actions.process(request("clean", " a  b \n c \n"))["text"], "a b\nc")
        self.assertEqual(actions.process(request("uppercase", "Straße"))["text"], "STRASSE")
        self.assertEqual(actions.process(request("lowercase", "HELLO"))["text"], "hello")

    def test_image_search_encodes_without_network(self):
        query = 'cats & dogs #雪 $(echo nope) "test"'
        with patch("urllib.request.urlopen", side_effect=AssertionError("No network")):
            result = actions.process(request("image_search", query))
        url = urlparse(result["url"])
        self.assertEqual((url.scheme, url.netloc, url.path), ("https", "www.google.com", "/search"))
        self.assertEqual(parse_qs(url.query), {"tbm": ["isch"], "q": [query]})

    def test_validation(self):
        for invalid in [None, [], {}, request("unknown"), request(text=" "),
                        request(text="x" * 16001), request("image_search", "x" * 501),
                        {**request(), "options": []}, {**request(), "action": []},
                        {**request(), "version": 2}]:
            with self.subTest(invalid=type(invalid)):
                with self.assertRaises(ValueError):
                    actions.process(invalid)

    def test_request_limits_and_invalid_json(self):
        for data in [b"x" * 128001, b"not json\n", b"\xff"]:
            with self.assertRaises(ValueError):
                actions.read_request(io.BytesIO(data))

    def test_protocol_cli_and_no_shell_interpolation(self):
        text = '$(touch /tmp/SHOULD_NOT_RUN); <b>text</b>\n"quoted"'
        result = subprocess.run([sys.executable, str(ROOT / "scripts/text_actions.py")],
                                input=json.dumps(request("uppercase", text)) + "\n",
                                text=True, capture_output=True, check=True, timeout=5)
        response = json.loads(result.stdout)
        self.assertTrue(response["ok"])
        self.assertEqual(response["text"], text.upper())
        self.assertEqual(result.stderr, "")

    def test_protocol_cli_error(self):
        result = subprocess.run([sys.executable, str(ROOT / "scripts/text_actions.py")],
                                input="broken\n", text=True, capture_output=True, timeout=5)
        self.assertFalse(json.loads(result.stdout)["ok"])
        self.assertEqual(result.returncode, 0)


class ExternalProcessorTest(unittest.TestCase):
    def test_missing_model_never_contacts_server(self):
        with patch.dict("os.environ", {}, clear=True), patch("urllib.request.build_opener") as build:
            with self.assertRaises(ValueError):
                ollama.process(request("summarize"))
            build.assert_not_called()

    def test_mocked_local_model_request(self):
        opener = MagicMock()
        opener.open.return_value.__enter__.return_value.read.return_value = json.dumps(
            {"message": {"content": "Translated text"}}).encode()
        with patch.dict("os.environ", {"MSHELL_OLLAMA_MODEL": "test-model"}), \
                patch("urllib.request.build_opener", return_value=opener):
            result = ollama.process(request("translate"))
        req = opener.open.call_args.args[0]
        self.assertEqual(req.full_url, "http://127.0.0.1:11434/api/chat")
        payload = json.loads(req.data)
        self.assertFalse(payload["stream"])
        self.assertIn("Arabic", payload["messages"][0]["content"])
        self.assertEqual(payload["messages"][1]["content"], request()["text"])
        self.assertEqual(result["text"], "Translated text")

    def test_redirect_refused(self):
        with self.assertRaises(ValueError):
            ollama.NoRedirect().redirect_request(None, None, 302, "", {}, "https://example.com")

    def test_invalid_model_response(self):
        opener = MagicMock()
        with patch.dict("os.environ", {"MSHELL_OLLAMA_MODEL": "test-model"}), \
                patch("urllib.request.build_opener", return_value=opener):
            for data in [b"invalid", b"[]", b'{}', b"x" * 256001,
                         json.dumps({"message": {"content": "x" * 64001}}).encode()]:
                opener.open.return_value.__enter__.return_value.read.return_value = data
                with self.assertRaises(ValueError):
                    ollama.process(request("summarize"))


if __name__ == "__main__":
    unittest.main()
