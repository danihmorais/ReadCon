"""Prepare the release before generating the offline manifest."""
from hashlib import sha256
from pathlib import Path
import re
import shutil
import subprocess

root = Path("build/web")
index = root / "index.html"
html = index.read_text(encoding="utf-8")

# Give the bridges one content-specific URL. An older service worker can
# still control the tab that first receives the updated index.
pattern = r'  <script defer src="([\w-]+\.js)"></script>\n'
scripts = re.findall(pattern, html)
if not scripts or scripts[0] != "feature_assets.js" or scripts[-1] != "readcon_pwa.js":
    raise SystemExit("Unexpected ReadCon bridge order")
bundle = "\n;\n".join((root / name).read_text(encoding="utf-8") for name in scripts)
# Preserve public JS interop names and script order. Do not tree-shake or
# rewrite expressions. Hash only the bytes that will actually be published.
bundle = subprocess.run(
    ["node_modules/.bin/esbuild", "--minify-whitespace", "--minify-identifiers",
     "--legal-comments=inline", "--charset=utf8"],
    input=bundle, text=True, capture_output=True, check=True,
).stdout
if not bundle.strip():
    raise SystemExit("Empty ReadCon bridge bundle")
name = "bridges." + sha256(bundle.encode()).hexdigest()[:16] + ".js"
(root / name).write_text(bundle, encoding="utf-8")
html = re.sub(pattern, "", html)
tags = [f'  <script defer src="{name}"></script>']
# Only preload the actual JS entry point, never a deferred Dart fragment.
entries = [p.name for p in root.glob("main.dart.*.js")
           if re.fullmatch(r"main\.dart\.[a-f0-9]+\.js", p.name)]
if len(entries) == 1:
    tags.append(f'  <link rel="preload" as="script" href="{entries[0]}">')
index.write_text(html.replace("</head>", "\n".join(tags) + "\n</head>"), encoding="utf-8")

for package, target in [
    ("pdf-lib/dist/pdf-lib.min.js.map", "card-assets"),
    ("tesseract.js/dist/tesseract.min.js.map", "tesseract"),
    ("@azure/msal-browser/lib/msal-browser.min.js.map", "msal"),
]:
    source = Path("node_modules") / package
    if source.is_file():
        shutil.copyfile(source, root / target / source.name)
