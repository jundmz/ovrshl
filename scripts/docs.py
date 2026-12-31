#!/usr/bin/env python3
"""Cache ONE official documentation page as searchable text; never crawl links."""
import argparse
from html.parser import HTMLParser
from pathlib import Path
import re
from urllib.parse import urlparse
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]


class PageText(HTMLParser):
    def __init__(self):
        super().__init__()
        self.parts = []
        self.ignored = 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style"):
            self.ignored += 1
        if not self.ignored and tag in ("p", "div", "section", "li", "br", "pre", "h1", "h2", "h3", "tr"):
            self.parts.append("\n")

    def handle_endtag(self, tag):
        if tag in ("script", "style"):
            self.ignored = max(0, self.ignored - 1)
        if not self.ignored and tag in ("p", "div", "section", "li", "pre", "h1", "h2", "h3", "tr"):
            self.parts.append("\n")

    def handle_data(self, data):
        if not self.ignored:
            self.parts.append(data)

    def text(self):
        return "\n".join(line for raw in "".join(self.parts).splitlines()
                         if (line := re.sub(r"[ \t]+", " ", raw).strip()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    args = parser.parse_args()
    url = urlparse(args.url)
    if url.scheme != "https" or url.netloc not in ("doc.qt.io", "quickshell.org"):
        parser.error("Use an HTTPS URL on doc.qt.io or quickshell.org")
    name = re.sub(r"[^a-zA-Z0-9._-]+", "_", url.netloc + url.path).strip("_")
    destination = ROOT / ".cache" / "docs" / (name + ".txt")
    request = Request(args.url, headers={"User-Agent": "ovrshl-doc-cache/1.0"})
    with urlopen(request, timeout=30) as response:
        html = response.read().decode("utf-8")
    page = PageText()
    page.feed(html)
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(f"Source: {args.url}\n\n{page.text()}\n")
    print(destination.relative_to(ROOT))


if __name__ == "__main__":
    main()
