"""Convert the whitepaper of a study to PDF with a Chromium-based browser.

Usage: python scripts/build_whitepaper.py STUDY

The browser is found automatically; set BROWSER_PATH to choose another one.
"""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown

ROOT = Path(__file__).resolve().parents[1]
CANDIDATES = [
    "msedge",
    "google-chrome",
    "chromium",
    "chrome",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
]
STYLE = """
@page { size: A4; margin: 20mm 19mm; }
body { font: 10.5pt/1.5 "Segoe UI", Helvetica, Arial, sans-serif; color: #191919; }
h1 { font-size: 21pt; line-height: 1.2; margin: 0 0 8pt; }
h2 { font-size: 14pt; margin: 18pt 0 5pt; }
h3 { font-size: 11.5pt; margin: 13pt 0 4pt; }
h2, h3 { break-after: avoid; }
p { margin: 0 0 7pt; orphans: 3; widows: 3; }
li { margin-bottom: 3pt; }
a { color: #1757ac; overflow-wrap: anywhere; }
blockquote { margin: 8pt 0; text-align: center; font-size: 12pt; }
table { border-collapse: collapse; width: 100%; margin: 8pt 0; font-size: 9.5pt; }
th, td { border-bottom: 1px solid #d5d5d5; padding: 4pt 6pt; text-align: left; }
td { vertical-align: top; }
th { border-bottom: 1.5px solid #555; }
tr, pre, img { break-inside: avoid; }
img { display: block; margin: 10pt auto 4pt; max-width: 100%; max-height: 63mm; }
p:has(> img) { break-after: avoid; margin: 0; }
code { font: 9pt Consolas, Menlo, monospace; background: #f3f3f3; padding: 0 2pt; }
pre { background: #f3f3f3; padding: 7pt 9pt; tab-size: 4; }
pre code { padding: 0; }
"""


def find_browser() -> str:
    """Return the first available browser."""
    for candidate in [os.environ.get("BROWSER_PATH", ""), *CANDIDATES]:
        if candidate and (path := shutil.which(candidate)):
            return path
    sys.exit("No Chromium-based browser found. Set BROWSER_PATH.")


def main() -> None:
    """Build the PDF from the Markdown source."""
    if len(sys.argv) != 2:
        sys.exit("usage: build_whitepaper.py STUDY")
    docs = ROOT / "studies" / sys.argv[1] / "docs"
    source, target = docs / "whitepaper.md", docs / "whitepaper.pdf"
    if not source.exists():
        sys.exit(f"There is no {source.relative_to(ROOT)}")
    text = source.read_text(encoding="utf-8")
    title = text.split("\n", 1)[0].removeprefix("# ")
    body = markdown.markdown(text, extensions=["extra", "sane_lists"])
    page = (
        f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
        f"<title>{title}</title>"
        f'<base href="{docs.as_uri()}/">'
        f"<style>{STYLE}</style></head><body>{body}</body></html>"
    )
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        html = Path(folder) / "whitepaper.html"
        html.write_text(page, encoding="utf-8")
        subprocess.run(
            [
                find_browser(),
                "--headless=new",
                "--disable-gpu",
                f"--user-data-dir={folder}/profile",
                "--no-pdf-header-footer",
                f"--print-to-pdf={target}",
                html.as_uri(),
            ],
            check=True,
            capture_output=True,
            timeout=60,
        )
    print(f"Saved {target.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
