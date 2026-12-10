"""Embed verified Nerd Font symbols into this image's own ttyd client."""

import base64
import gzip
from pathlib import Path
import re
import subprocess
import time
import urllib.error
import urllib.request


def stock_page():
    process = subprocess.Popen(
        ["ttyd", "--interface", "127.0.0.1", "--port", "17681", "sh"],
        stdout=subprocess.DEVNULL,
    )
    try:
        for _ in range(100):
            if process.poll() is not None:
                raise RuntimeError("ttyd exited before serving its client")
            try:
                with urllib.request.urlopen("http://127.0.0.1:17681/", timeout=2) as response:
                    data = response.read()
                if data.startswith(b"\x1f\x8b"):
                    data = gzip.decompress(data)
                return data.decode("utf-8")
            except urllib.error.URLError:
                time.sleep(0.1)
        raise RuntimeError("Timed out fetching the stock ttyd client")
    finally:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


page = stock_page()
font = base64.b64encode(Path("symbols.ttf").read_bytes()).decode("ascii")
style = (
    '<style>@font-face{font-family:"Symbols Nerd Font Mono";'
    f'src:url(data:font/ttf;base64,{font}) format("truetype");'
    'font-weight:100 900;font-style:normal;font-display:block}</style>'
)
if page.count("</head>") != 1:
    raise RuntimeError("Unexpected ttyd HTML: missing unique head element")
page = page.replace("</head>", style + "</head>")

# Gate the bundled client on font readiness, before xterm measures or draws cells.
# Fail the build if upstream changes its single inline bundle layout.
bundles = re.findall(r"(<script\b[^>]*>)(.*?)(</script>)", page, flags=re.S)
if len(bundles) != 1 or "src=" in bundles[0][0] or not bundles[0][1].strip():
    raise RuntimeError("Unexpected ttyd script layout; review font initialization")
opening, code, closing = bundles[0]
gate = 'await document.fonts.load(\'16px "Symbols Nerd Font Mono"\');'
bundle = opening + "(async()=>{" + gate + "\n" + code + "\n})().catch(console.error);" + closing
page = page.replace(opening + code + closing, bundle, 1)
Path("index.html").write_text(page, encoding="utf-8")
