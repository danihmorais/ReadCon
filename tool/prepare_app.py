"""Prepare the release before generating the offline manifest."""
from hashlib import sha256
from pathlib import Path
import json
import os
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
preview = os.environ.get("READCON_PREVIEW") == "true"
push_config = "" if preview else os.environ.get("READCON_PUSH_CONFIG", "").strip()
if not preview:
    google = {"measurement": os.environ.get("READCON_GA4_ID", "").strip()}
    if google["measurement"]:
        if not re.fullmatch(r"G-[A-Z0-9]+", google["measurement"]):
            raise SystemExit("Invalid Google ID: measurement")
        version_source = Path("pubspec.yaml").read_text(encoding="utf-8")
        version_match = re.search(r"(?m)^version:\s*['\"]?([^\s'\"#]+)", version_source)
        if not version_match:
            raise SystemExit("Could not determine ReadCon version")
        google["version"] = version_match.group(1)
        services = Path("tool/google_services.js").read_text()
        bundle += "\n;\n" + services.replace("READCON_GOOGLE", json.dumps(google))
if push_config:
    settings = json.loads(push_config)
    allowed = {"apiKey", "appId", "projectId", "messagingSenderId", "vapidKey", "endpoint"}
    if set(settings) != allowed or not all(
        isinstance(value, str) and value.strip() for value in settings.values()
    ) or not settings["endpoint"].startswith("https://"):
        raise SystemExit("Configuração pública de notificações inválida")
    push = subprocess.run(
        ["node_modules/.bin/esbuild", "tool/push.mjs", "--bundle", "--format=iife",
         "--define:READCON_PUSH_CONFIG=" + json.dumps(settings)],
        text=True, capture_output=True, check=True,
    ).stdout
    bundle += "\n;\n" + push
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
