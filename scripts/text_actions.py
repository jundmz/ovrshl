#!/usr/bin/env python3
"""Offline text actions. One JSON request on stdin, one JSON response on stdout."""
import json
import sys
from urllib.parse import urlencode

MAX_TEXT = 16_000
MAX_REQUEST_BYTES = 128_000
LOCAL_ACTIONS = {"stats", "clean", "uppercase", "lowercase", "image_search"}
EXTERNAL_ACTIONS = {"summarize", "explain", "rewrite", "translate"}


def validate_request(request, actions=LOCAL_ACTIONS):
    if not isinstance(request, dict) or request.get("version") != 1:
        raise ValueError("Expected protocol version 1.")
    action = request.get("action")
    if not isinstance(action, str) or action not in actions:
        raise ValueError("Unsupported action.")
    text = request.get("text")
    if not isinstance(text, str) or not text.strip():
        raise ValueError("Enter some text first.")
    if len(text) > MAX_TEXT:
        raise ValueError(f"Text must be at most {MAX_TEXT} characters.")
    options = request.get("options", {})
    if not isinstance(options, dict):
        raise ValueError("Options must be an object.")
    language = options.get("language", "English")
    if not isinstance(language, str) or not language.strip() or len(language) > 80:
        raise ValueError("Target language must be between 1 and 80 characters.")
    return action, text, language.strip()


def read_request(stream):
    line = stream.readline(MAX_REQUEST_BYTES + 1)
    if len(line) > MAX_REQUEST_BYTES:
        raise ValueError("Request is too large.")
    try:
        return json.loads(line)
    except (ValueError, UnicodeError) as error:
        raise ValueError("Invalid JSON request.") from error


def process(request):
    action, text, _ = validate_request(request)
    url = ""
    if action == "stats":
        result = f"Characters: {len(text)}\nWords: {len(text.split())}\nLines: {len(text.splitlines())}"
    elif action == "clean":
        result = "\n".join(" ".join(line.split()) for line in text.strip().splitlines())
    elif action == "uppercase":
        result = text.upper()
    elif action == "lowercase":
        result = text.lower()
    else:
        query = text.strip()
        if len(query) > 500:
            raise ValueError("Image-search queries must be at most 500 characters.")
        url = "https://www.google.com/search?" + urlencode({"tbm": "isch", "q": query})
        result = "Image-search link ready. Nothing has been sent.\nOpen Google Images to send this query to Google:\n\n" + query
    return {"version": 1, "ok": True, "text": result, "url": url}


def main():
    try:
        response = process(read_request(sys.stdin.buffer))
    except ValueError as error:
        response = {"version": 1, "ok": False, "error": str(error)}
    print(json.dumps(response, ensure_ascii=True))


if __name__ == "__main__":
    main()
