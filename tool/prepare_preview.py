"""Create a separate online-only preview tree, outside the Pages artifact."""
from pathlib import Path
import json
import shutil

source = Path("build/web")
target = Path("build/private/app-teste")
shutil.copytree(source, target, ignore=shutil.ignore_patterns(
    "*.map", "sw.js", "flutter_service_worker.js", "precache_manifest.json"
))
index = target / "index.html"
html = index.read_text()
base = '<base href="/ReadCon/app/">'
if html.count(base) != 1:
    raise SystemExit("Base do app inesperada")
index.write_text(html.replace(base, '<base href="/app-teste/">')
                 .replace("<title>ReadCon</title>", "<title>ReadCon Teste</title>")
                 .replace('content="ReadCon"', 'content="ReadCon Teste"'))
manifest = target / "manifest.json"
settings = json.loads(manifest.read_text())
settings.update(name="ReadCon Teste", short_name="ReadCon Teste")
manifest.write_text(json.dumps(settings))
